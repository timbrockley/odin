//--------------------------------------------------------------------------------
// Copyright 2026 Tim Brockley. All rights reserved.
// This software is licensed under the MIT License.
//--------------------------------------------------------------------------------
package system
//--------------------------------------------------------------------------------
import "core:fmt"
import "core:math/bits"
import "core:mem"
import "core:os"
import "core:strings"
import "core:unicode/utf8"
//--------------------------------------------------------------------------------
Error :: union #shared_nil {
	SystemError,
	mem.Allocator_Error,
	os.Error,
	os.General_Error,
}
SystemError :: enum {
	None,
	InvalidValue,
	InvalidKey,
	InvalidEncodedHexCharacter,
	InvalidHexValue,
	InvalidHexStringLength,
	InvalidCodepoint,
	InvalidSurrogate,
	InvalidIndex,
	InvalidBufferLength,
	InvalidEscapeSequence,
	InvalidIntegerType,
}
//--------------------------------------------------------------------------------
parseEnvFile :: proc(
	filepath: string,
	options: parseEnvOptions = {},
	allocator := context.allocator,
) -> (
	map[string]string,
	Error,
) {
	//------------------------------------------------------------
	data, err := readFile(filepath, allocator)
	//------------------------------------------------------------
	defer delete(data)
	//------------------------------------------------------------
	return parseEnvString(data, options, allocator)
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
parseEnvOptions :: struct {
	ignore_errors: bool,
	print_errors:  bool,
	unescape:      bool,
}
//--------------------------------------------------------------------------------
parseEnvString :: proc(
	data: string,
	options: parseEnvOptions = {},
	allocator := context.allocator,
) -> (
	env_map: map[string]string,
	err: Error,
) {
	//------------------------------------------------------------
	lines := strings.split_lines(data, allocator) or_return
	defer delete(lines, allocator)
	//------------------------------------------------------------
	for line in lines {
		//------------------------------------------------------------
		line := strings.trim_space(line)
		//------------------------------------------------------------
		if len(line) == 0 || line[0] == '#' || line[0] == ';' do continue
		//------------------------------------------------------------
		pos := strings.index_byte(line, '=')
		if pos > 0 {
			//------------------------------------------------------------
			key := strings.trim_space(line[:pos])
			value: string
			//------------------------------------------------------------
			if !checkKeyName(key) {
				//------------------------------------------------------------
				if options.print_errors do fmt.eprintfln("invalid key: %s", key)
				err = .InvalidKey
				if !options.ignore_errors do continue
				break
				//------------------------------------------------------------
			}
			//------------------------------------------------------------
			raw_value := strings.trim_space(line[pos + 1:])
			//------------------------------------------------------------
			if len(raw_value) > 0 {
				//------------------------------------------------------------
				if len(raw_value) == 1 && (raw_value[0] == 0x22 || raw_value[0] == 0x27) {
					//------------------------------------------------------------
					if options.print_errors do fmt.eprintln("invalid value: open quotation marks")
					err = .InvalidValue
					if options.ignore_errors do continue
					break
					//------------------------------------------------------------
				} else if len(raw_value) >= 2 {
					//------------------------------------------------------------
					if raw_value[0] == 0x22 && raw_value[len(raw_value) - 1] != 0x22 ||
					   raw_value[0] == 0x27 && raw_value[len(raw_value) - 1] != 0x27 ||
					   raw_value[0] != 0x22 && raw_value[len(raw_value) - 1] == 0x22 ||
					   raw_value[0] != 0x27 && raw_value[len(raw_value) - 1] == 0x27 {
						//------------------------------------------------------------
						if options.print_errors do fmt.eprintfln("invalid value: %s = %s", key, raw_value)
						err = .InvalidValue
						if options.ignore_errors do continue
						break
						//------------------------------------------------------------
					} else if raw_value[0] == 0x22 || raw_value[0] == 0x27 {
						//------------------------------------------------------------
						value = raw_value[1:len(raw_value) - 1]
						//------------------------------------------------------------
					} else {
						//------------------------------------------------------------
						value = raw_value
						//------------------------------------------------------------
					}
					//------------------------------------------------------------
				}
				//------------------------------------------------------------
			}
			//------------------------------------------------------------
			if len(key) > 0 {
				if options.unescape {
					env_map[key] = envUnescape(value, allocator) or_return
				} else {
					env_map[key] = strings.clone(value, allocator) or_return
				}
			}
			//------------------------------------------------------------
		}
		//------------------------------------------------------------
	}
	//------------------------------------------------------------
	return env_map, err
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
destroyEnvMap :: proc(env_map: ^map[string]string, allocator := context.allocator) {
	//--------------------------------------------------------------------------------
	for _, value in env_map^ {
		delete(value, allocator)
	}
	delete(env_map^)
	//--------------------------------------------------------------------------------
}
//--------------------------------------------------------------------------------
readFrom :: proc(data: []$T, index: int) -> (T, Error) {
	//--------------------------------------------------------------------------------
	if index < 0 || index >= len(data) do return T{}, .InvalidIndex
	//--------------------------------------------------------------------------------
	return data[index], nil
	//--------------------------------------------------------------------------------
}
//--------------------------------------------------------------------------------
writeTo :: proc(data: []$T, index: int, value: T) -> Error {
	//--------------------------------------------------------------------------------
	if index < 0 || index >= len(data) do return .InvalidIndex
	//--------------------------------------------------------------------------------
	data[index] = value
	//--------------------------------------------------------------------------------
	return nil
	//--------------------------------------------------------------------------------
}
//--------------------------------------------------------------------------------
bufferRange :: proc {
	readFromBuffer,
}
//--------------------------------------------------------------------------------
readFromBuffer :: proc(buffer: []$T, index: int, length: int) -> ([]T, Error) {
	//--------------------------------------------------------------------------------
	if index < 0 || index > 0 && index >= len(buffer) do return nil, .InvalidIndex
	if length <= 0 || length > len(buffer) - index do return nil, .InvalidBufferLength
	//--------------------------------------------------------------------------------
	return buffer[index:index + length], nil
	//--------------------------------------------------------------------------------
}
//--------------------------------------------------------------------------------
writeToBuffer :: proc(
	source: []$T,
	source_index: int,
	target: []T,
	target_index: int,
	length: int,
) -> Error {
	//--------------------------------------------------------------------------------
	if source_index < 0 || source_index > 0 && source_index >= len(source) do return .InvalidIndex
	if target_index < 0 || target_index > 0 && target_index >= len(target) do return .InvalidIndex
	//--------------------------------------------------------------------------------
	if length <= 0 do return .InvalidBufferLength
	if length > len(source) - source_index do return .InvalidBufferLength
	if length > len(target) - target_index do return .InvalidBufferLength
	//--------------------------------------------------------------------------------
	copy(target[target_index:target_index + length], source[source_index:source_index + length])
	//--------------------------------------------------------------------------------
	return nil
	//--------------------------------------------------------------------------------
}
//--------------------------------------------------------------------------------
envEscape :: proc(data: string, allocator := context.allocator) -> (output: string, err: Error) {
	//------------------------------------------------------------
	output_length := envEscapeLength(data)
	output_bytes := make([]u8, output_length, allocator) or_return
	output_index := 0
	//------------------------------------------------------------
	for code_point in data {
		//------------------------------------------------------------
		switch code_point {
		//------------------------------------------------------------
		case 0x07, 0x08, 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x22, 0x27, 0x1B, 0x5C:
			writeTo(output_bytes, output_index, 0x5C) or_return
			output_index += 1
			switch code_point {
			case 0x07:
				writeTo(output_bytes, output_index, 'a') or_return
			case 0x08:
				writeTo(output_bytes, output_index, 'b') or_return
			case 0x09:
				writeTo(output_bytes, output_index, 't') or_return
			case 0x0A:
				writeTo(output_bytes, output_index, 'n') or_return
			case 0x0B:
				writeTo(output_bytes, output_index, 'v') or_return
			case 0x0C:
				writeTo(output_bytes, output_index, 'f') or_return
			case 0x0D:
				writeTo(output_bytes, output_index, 'r') or_return
			case 0x1B:
				writeTo(output_bytes, output_index, 'e') or_return
			case 0x22, 0x27, 0x5C:
				writeTo(output_bytes, output_index, u8(code_point & 0xFF)) or_return
			}
			output_index += 1
		//------------------------------------------------------------
		case:
			switch {
			//------------------------------------------------------------
			case code_point > 0xFFFF:
				//------------------------------------------------------------
				writeUnicodeHex8(
					code_point,
					bufferRange(output_bytes, output_index, 10) or_return,
				) or_return
				output_index += 10
			//------------------------------------------------------------
			case code_point > 0x7FFF:
				//------------------------------------------------------------
				writeUnicodeHex4(
					code_point,
					bufferRange(output_bytes, output_index, 6) or_return,
				) or_return
				output_index += 6
			//------------------------------------------------------------
			case code_point > 0x7F:
				//------------------------------------------------------------
				writeUnicodeHex4(
					code_point,
					bufferRange(output_bytes, output_index, 6) or_return,
				) or_return
				output_index += 6
			//------------------------------------------------------------
			case code_point < 0x20 || code_point == 0x7F:
				//------------------------------------------------------------
				writeUnicodeHex4(
					code_point,
					bufferRange(output_bytes, output_index, 6) or_return,
				) or_return
				output_index += 6
			//------------------------------------------------------------
			case:
				//------------------------------------------------------------
				writeTo(output_bytes, output_index, u8(code_point & 0xFF)) or_return
				output_index += 1
			//------------------------------------------------------------
			}
		//------------------------------------------------------------
		}
		//------------------------------------------------------------
	}
	//------------------------------------------------------------
	return string(output_bytes), err
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
envUnescape :: proc(data: string, allocator := context.allocator) -> (output: string, err: Error) {
	//------------------------------------------------------------
	output_length := envUnescapeLength(data) or_return
	output_bytes := make([]u8, output_length, allocator) or_return
	output_index := 0
	//------------------------------------------------------------
	data_bytes := transmute([]u8)data
	data_index := 0
	//------------------------------------------------------------
	for data_index < len(data_bytes) {
		//------------------------------------------------------------
		byte := readFrom(data_bytes, data_index) or_return
		//------------------------------------------------------------
		switch byte {
		//------------------------------------------------------------
		case 0x5C:
			//------------------------------------------------------------
			data_index += 1
			//------------------------------------------------------------
			if data_index >= len(data_bytes) {err = .InvalidEscapeSequence; break}
			//------------------------------------------------------------
			next_byte := readFrom(data_bytes, data_index) or_return
			//------------------------------------------------------------
			switch next_byte {
			//------------------------------------------------------------
			case 'a', 'b', 't', 'n', 'v', 'f', 'r', 'e', 0x22, 0x27, 0x5C:
				switch next_byte {
				case 'a':
					writeTo(output_bytes, output_index, 0x07) or_return
				case 'b':
					writeTo(output_bytes, output_index, 0x08) or_return
				case 't':
					writeTo(output_bytes, output_index, 0x09) or_return
				case 'n':
					writeTo(output_bytes, output_index, 0x0A) or_return
				case 'v':
					writeTo(output_bytes, output_index, 0x0B) or_return
				case 'f':
					writeTo(output_bytes, output_index, 0x0C) or_return
				case 'r':
					writeTo(output_bytes, output_index, 0x0D) or_return
				case 'e':
					writeTo(output_bytes, output_index, 0x1B) or_return
				case 0x22, 0x27, 0x5C:
					writeTo(output_bytes, output_index, next_byte) or_return
				}
				data_index += 1
				output_index += 1
			//------------------------------------------------------------
			case 'U':
				//------------------------------------------------------------
				data_index += 1
				//------------------------------------------------------------
				if data_index + 8 > len(data_bytes) {err = .InvalidEscapeSequence; break}
				//------------------------------------------------------------
				code_point, read_err := readHexValue(
					rune,
					bufferRange(data_bytes, data_index, 8) or_return,
				)
				if read_err != nil {err = read_err; break}
				//------------------------------------------------------------
				buffer, length := utf8.encode_rune(code_point)
				copy(bufferRange(output_bytes, output_index, length) or_return, buffer[:length])
				//------------------------------------------------------------
				data_index += 8
				output_index += length
			//------------------------------------------------------------
			case 'u':
				//------------------------------------------------------------
				data_index += 1
				//------------------------------------------------------------
				if data_index + 4 > len(data_bytes) {err = .InvalidEscapeSequence; break}
				//------------------------------------------------------------
				code_point, read_err := readHexValue(
					rune,
					bufferRange(data_bytes, data_index, 4) or_return,
				)
				if read_err != nil {err = read_err; break}
				//------------------------------------------------------------
				if code_point >= 0xD800 && code_point <= 0xDBFF {
					//------------------------------------------------------------
					data_index += 4
					//------------------------------------------------------------
					if data_index + 6 > len(data_bytes) {err = .InvalidEscapeSequence; break}
					//------------------------------------------------------------
					byte = readFrom(data_bytes, data_index) or_return
					next_byte = readFrom(data_bytes, data_index + 1) or_return
					//------------------------------------------------------------
					if byte != 0x5C || next_byte != 'u' {err = .InvalidEscapeSequence; break}
					//------------------------------------------------------------
					data_index += 2
					//------------------------------------------------------------
					H := code_point
					code_point, read_err = readHexValue(
						rune,
						bufferRange(data_bytes, data_index, 4) or_return,
					)
					if read_err != nil {err = read_err; break}
					//------------------------------------------------------------
					if code_point < 0xDC00 ||
					   code_point > 0xDFFF {err = .InvalidEscapeSequence; break}
					//------------------------------------------------------------
					L := code_point; code_point, err = surrogatesToCodepoint(H, L)
					if err != nil do break
					//------------------------------------------------------------
				}
				//------------------------------------------------------------
				buffer, length := utf8.encode_rune(code_point)
				copy(bufferRange(output_bytes, output_index, length) or_return, buffer[:length])
				//------------------------------------------------------------
				data_index += 4
				output_index += length
			//------------------------------------------------------------
			case:
				//------------------------------------------------------------
				err = .InvalidEscapeSequence
				break
			//------------------------------------------------------------
			}
		//------------------------------------------------------------
		case:
			//------------------------------------------------------------
			writeTo(output_bytes, output_index, byte) or_return
			data_index += 1
			output_index += 1
		//------------------------------------------------------------
		}
		//------------------------------------------------------------
		if err != nil do break
		//------------------------------------------------------------
	}
	//------------------------------------------------------------
	return string(output_bytes[0:output_index]), err
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
envEscapeLength :: proc(data: string) -> int {
	//------------------------------------------------------------
	length := len(data)
	//------------------------------------------------------------
	for code_point in data {
		switch code_point {
		case 0x07, 0x08, 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x1B, 0x22, 0x27, 0x5C:
			length += 1
		case:
			switch {
			case code_point > 0xFFFF:
				length += 6
			case code_point > 0x07FF:
				length += 3
			case code_point > 0x7F:
				length += 4
			// todo
			case code_point < 0x20 || code_point == 0x7F:
				length += 5
			}
		}
	}
	//------------------------------------------------------------
	return length
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
envUnescapeLength :: proc(data: string) -> (length: int, err: Error) {
	//------------------------------------------------------------
	data_bytes := transmute([]u8)data
	//------------------------------------------------------------
	length = len(data_bytes)
	//------------------------------------------------------------
	data_index := 0
	for data_index < len(data_bytes) {
		//--------------------- ---------------------------------------
		byte := readFrom(data_bytes, data_index) or_return
		//------------------------------------------------------------
		switch byte {
		//------------------------------------------------------------
		case 0x5C:
			//------------------------------------------------------------
			data_index += 1
			//------------------------------------------------------------
			if data_index >= len(data_bytes) {err = .InvalidEscapeSequence; break}
			//------------------------------------------------------------
			next_byte := readFrom(data_bytes, data_index) or_return
			//------------------------------------------------------------
			switch next_byte {
			//------------------------------------------------------------
			case 'a', 'b', 't', 'n', 'v', 'f', 'r', 'e', 0x22, 0x27, 0x5C:
				//------------------------------------------------------------
				length -= 1
				//------------------------------------------------------------
				data_index += 1
			//------------------------------------------------------------
			case 'U':
				//------------------------------------------------------------
				data_index += 1
				//------------------------------------------------------------
				if data_index + 8 > len(data_bytes) {err = .InvalidEscapeSequence; break}
				//------------------------------------------------------------
				length -= 6
				//------------------------------------------------------------
				data_index += 8
			//------------------------------------------------------------
			case 'u':
				//------------------------------------------------------------
				data_index += 1
				//------------------------------------------------------------
				if data_index + 4 > len(data_bytes) {err = .InvalidEscapeSequence; break}
				//------------------------------------------------------------
				code_point, read_err := readHexValue(
					rune,
					bufferRange(data_bytes, data_index, 4) or_return,
				)
				if read_err != nil {err = read_err; break}
				//------------------------------------------------------------
				if code_point >= 0xD800 && code_point <= 0xDBFF {
					//------------------------------------------------------------
					data_index += 4
					//------------------------------------------------------------
					if data_index + 6 > len(data_bytes) {err = .InvalidEscapeSequence; break}
					//------------------------------------------------------------
					byte = readFrom(data_bytes, data_index) or_return
					next_byte = readFrom(data_bytes, data_index + 1) or_return
					//------------------------------------------------------------
					if byte != 0x5C || next_byte != 'u' {err = .InvalidEscapeSequence; break}
					//------------------------------------------------------------
					data_index += 2
					//------------------------------------------------------------
					code_point, read_err = readHexValue(
						rune,
						bufferRange(data_bytes, data_index, 4) or_return,
					)
					if read_err != nil {err = read_err; break}
					//------------------------------------------------------------
					if code_point < 0xDC00 ||
					   code_point > 0xDFFF {err = .InvalidEscapeSequence; break}
					//------------------------------------------------------------
					length -= 8
					//------------------------------------------------------------
					data_index += 6
					//------------------------------------------------------------
				} else {
					//------------------------------------------------------------
					switch {
					case code_point < 0x80:
						length -= 5
					case code_point < 0x800:
						length -= 4
					case code_point < 0x10000:
						length -= 3
					}
					//------------------------------------------------------------
					data_index += 4
					//------------------------------------------------------------
				}
			//------------------------------------------------------------
			case:
				//------------------------------------------------------------
				err = .InvalidEscapeSequence
				break
			//------------------------------------------------------------
			}
		//------------------------------------------------------------
		case:
			//------------------------------------------------------------
			data_index += 1
		//------------------------------------------------------------
		}
		//------------------------------------------------------------
		if err != nil do break
		//------------------------------------------------------------
	}
	//------------------------------------------------------------
	return length, err
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
codePointToSurrogates :: proc(code_point: rune) -> (rune, rune, Error) {
	//------------------------------------------------------------
	if code_point < 0x10000 || code_point > 0x10FFFF do return 0, 0, .InvalidCodepoint
	//------------------------------------------------------------
	H := (code_point - 0x10000) / 0x400 + 0xD800
	L := (code_point - 0x10000) % 0x400 + 0xDC00
	//------------------------------------------------------------
	return H, L, nil
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
surrogatesToCodepoint :: proc(H: rune, L: rune) -> (rune, Error) {
	//------------------------------------------------------------
	if H < 0xD800 do return 0, .InvalidSurrogate
	if H > 0xDBFF do return 0, .InvalidSurrogate
	if L < 0xDC00 do return 0, .InvalidSurrogate
	if L > 0xDFFF do return 0, .InvalidSurrogate
	//------------------------------------------------------------
	return (H - 0xD800) * 0x400 + (L - 0xDC00) + 0x10000, nil
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
hexValueEncode :: proc(value: u8) -> (u8, Error) {
	//------------------------------------------------------------
	switch value {
	case 0 ..= 9:
		return value + '0', nil
	case 10 ..= 15:
		return value + 'A' - 10, nil
	case:
		return 0, .InvalidHexValue
	}
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
hexValueDecode :: proc(char: u8) -> (u8, Error) {
	//------------------------------------------------------------
	switch char {
	case '0' ..= '9':
		return char - '0', nil
	case 'A' ..= 'F':
		return char - 'A' + 10, nil
	case 'a' ..= 'f':
		return char - 'a' + 10, nil
	case:
		return 0, .InvalidEncodedHexCharacter
	}
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
readHexValue :: proc($T: typeid, buffer: []u8) -> (integer: T, err: Error) {
	//------------------------------------------------------------
	for i := len(buffer) - 1; i >= 0; i -= 1 {
		hex_value, err := hexValueDecode(buffer[i])
		if err != nil do return 0, err
		shift := u8((len(buffer) - 1 - i) * 4)
		integer += T(hex_value) << shift
	}
	//------------------------------------------------------------
	return integer, nil
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
writeHexValue :: proc(code_point: rune, buffer: []u8) -> (err: Error) {
	//------------------------------------------------------------
	if code_point > 0x10FFFF do return .InvalidCodepoint
	if len(buffer) < 1 || len(buffer) > 8 do return .InvalidBufferLength
	if (len(buffer) * 4) < bits.len(u32(code_point)) do return .InvalidBufferLength
	//------------------------------------------------------------
	for i := 0; i < len(buffer); i += 1 {
		shift := u32((len(buffer) - 1 - i) * 4)
		hex_value := u8((code_point >> shift) & 0xF)
		buffer[i], err = hexValueEncode(hex_value)
		if err != nil do return err
	}
	//------------------------------------------------------------
	return nil
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
writeUnicodeHex4 :: proc(code_point: rune, buffer: []u8) -> Error {
	//------------------------------------------------------------
	if code_point > 0xFFFF do return .InvalidCodepoint
	if len(buffer) < 6 do return .InvalidBufferLength
	//------------------------------------------------------------
	buffer[0] = 0x5C; buffer[1] = 'u'
	writeHexValue(code_point, buffer[2:6]) or_return
	//------------------------------------------------------------
	return nil
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
writeUnicodeHex8 :: proc(code_point: rune, buffer: []u8) -> Error {
	//------------------------------------------------------------
	if code_point > 0x10FFFF do return .InvalidCodepoint
	if len(buffer) < 10 do return .InvalidBufferLength
	//------------------------------------------------------------
	buffer[0] = 0x5C; buffer[1] = 'U'
	writeHexValue(code_point, buffer[2:10]) or_return
	//------------------------------------------------------------
	return nil
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
checkKeyName :: proc(key_name: string) -> bool {
	//------------------------------------------------------------
	if len(key_name) == 0 do return false
	//------------------------------------------------------------
	switch key_name[0] {
	case 'A' ..= 'Z', 'a' ..= 'z', '_':
	case:
		return false
	}
	//------------------------------------------------------------
	for index in 1 ..< len(key_name) {
		switch key_name[index] {
		case 'A' ..= 'Z', 'a' ..= 'z', '0' ..= '9', '_':
		case:
			return false
		}
	}
	//------------------------------------------------------------
	return true
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
writeFile :: proc(filepath: string, data: string, allocator := context.allocator) -> Error {
	//------------------------------------------------------------
	handle, err := os.open(filepath, os.O_CREATE | os.O_WRONLY | os.O_TRUNC, os.perm_number(0o700))
	defer os.close(handle)
	//------------------------------------------------------------
	_, err = os.write_string(handle, data)
	//------------------------------------------------------------
	return err
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
readFile :: proc(
	filepath: string,
	allocator := context.allocator,
) -> (
	output: string,
	err: Error,
) {
	//------------------------------------------------------------
	handle := os.open(filepath, os.O_RDONLY) or_return
	defer os.close(handle)
	//------------------------------------------------------------
	size := os.file_size(handle) or_return
	//------------------------------------------------------------
	buffer := make([]u8, size, allocator) or_return
	//------------------------------------------------------------
	bytes_read := os.read(handle, buffer[:]) or_return
	//------------------------------------------------------------
	return string(buffer[:bytes_read]), nil
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
