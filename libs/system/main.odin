package system

//--------------------------------------------------------------------------------
import ut "../unittest"
import "core:fmt"
import "core:mem"
//--------------------------------------------------------------------------------
main :: proc() {
	//--------------------------------------------------------------------------------
	ut.init({show_passes = false, skip_after_fail = false})
	//--------------------------------------------------------------------------------
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, context.allocator)
	//--------------------------------------------------------------------------------
	defer {
		if len(track.allocation_map) > 0 {
			fmt.eprintfln("=== %v allocations not freed: ===", len(track.allocation_map))
			for _, entry in track.allocation_map {fmt.eprintfln("- %v bytes @ %v", entry.size, entry.location)}
		}
		if len(track.bad_free_array) > 0 {
			fmt.eprintfln("=== %v incorrect frees: ===", len(track.bad_free_array))
			for entry in track.bad_free_array {fmt.eprintfln("- %p @ %v", entry.memory, entry.location)}
		}
		mem.tracking_allocator_destroy(&track)
	}
	//--------------------------------------------------------------------------------
	context.allocator = mem.tracking_allocator(&track)
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// checkKeyName
		//------------------------------------------------------------
		ut.compareBool("checkKeyName", checkKeyName("$"), false)
		ut.compareBool("checkKeyName", checkKeyName("."), false)
		ut.compareBool("checkKeyName", checkKeyName("-"), false)
		ut.compareBool("checkKeyName", checkKeyName("0"), false)
		ut.compareBool("checkKeyName", checkKeyName("a-b"), false)
		//------------------------------------------------------------
		ut.compareBool("checkKeyName", checkKeyName("_"), true)
		ut.compareBool("checkKeyName", checkKeyName("A"), true)
		ut.compareBool("checkKeyName", checkKeyName("a"), true)
		ut.compareBool("checkKeyName", checkKeyName("a1"), true)
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// codePointToSurrogates
		//------------------------------------------------------------
		H, L, code_point: rune
		err: Error
		//------------------------------------------------------------
		H, L, err = codePointToSurrogates(0x1f427)
		//------------------------------------------------------------
		ut.compareInteger("codePointToSurrogates", u16(H), 55357)
		ut.compareInteger("codePointToSurrogates", u16(L), 56359)
		ut.compareError("codePointToSurrogates", err, Error(nil))
		//------------------------------------------------------------
		_, _, err = codePointToSurrogates(0x9FFF)
		//------------------------------------------------------------
		ut.compareError("codePointToSurrogates", err, .InvalidCodepoint)
		//------------------------------------------------------------
		_, _, err = codePointToSurrogates(0x110000)
		//------------------------------------------------------------
		ut.compareError("codePointToSurrogates", err, .InvalidCodepoint)
		//------------------------------------------------------------
		// surrogatesToCodepoint
		//------------------------------------------------------------
		code_point, err = surrogatesToCodepoint(H, L)
		//------------------------------------------------------------
		ut.compareInteger("surrogatesToCodepoint", u32(code_point), 0x1f427)
		ut.compareError("surrogatesToCodepoint", err, Error(nil))
		//------------------------------------------------------------
		_, err = surrogatesToCodepoint(0xD7FF, 0)
		//------------------------------------------------------------
		ut.compareError("surrogatesToCodepoint", err, .InvalidSurrogate)
		//------------------------------------------------------------
		_, err = surrogatesToCodepoint(0xDC00, 0)
		//------------------------------------------------------------
		ut.compareError("surrogatesToCodepoint", err, .InvalidSurrogate)
		//------------------------------------------------------------
		_, err = surrogatesToCodepoint(0xD800, 0xDBFF)
		//------------------------------------------------------------
		ut.compareError("surrogatesToCodepoint", err, .InvalidSurrogate)
		//------------------------------------------------------------
		_, err = surrogatesToCodepoint(0xD800, 0xE000)
		//------------------------------------------------------------
		ut.compareError("surrogatesToCodepoint", err, .InvalidSurrogate)
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// hexValueEncode
		//------------------------------------------------------------
		test_cases := []struct {
			data:           u8,
			expected:       u8,
			expected_error: Error,
		} {
			{data = 0, expected = '0', expected_error = Error(nil)},
			{data = 1, expected = '1', expected_error = Error(nil)},
			{data = 2, expected = '2', expected_error = Error(nil)},
			{data = 3, expected = '3', expected_error = Error(nil)},
			{data = 4, expected = '4', expected_error = Error(nil)},
			{data = 5, expected = '5', expected_error = Error(nil)},
			{data = 6, expected = '6', expected_error = Error(nil)},
			{data = 7, expected = '7', expected_error = Error(nil)},
			{data = 8, expected = '8', expected_error = Error(nil)},
			{data = 9, expected = '9', expected_error = Error(nil)},
			{data = 10, expected = 'A', expected_error = Error(nil)},
			{data = 11, expected = 'B', expected_error = Error(nil)},
			{data = 12, expected = 'C', expected_error = Error(nil)},
			{data = 13, expected = 'D', expected_error = Error(nil)},
			{data = 14, expected = 'E', expected_error = Error(nil)},
			{data = 15, expected = 'F', expected_error = Error(nil)},
			{data = 16, expected = 0, expected_error = .InvalidHexValue},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			result, err := hexValueEncode(test_case.data)
			ut.compareInteger("hexValueEncode", result, test_case.expected)
			ut.compareError("hexValueEncode", err, test_case.expected_error)
		}
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// hexValueDecode
		//------------------------------------------------------------
		test_cases := []struct {
			data:           u8,
			expected:       u8,
			expected_error: Error,
		} {
			{data = '0', expected = 0, expected_error = Error(nil)},
			{data = '1', expected = 1, expected_error = Error(nil)},
			{data = '2', expected = 2, expected_error = Error(nil)},
			{data = '3', expected = 3, expected_error = Error(nil)},
			{data = '4', expected = 4, expected_error = Error(nil)},
			{data = '5', expected = 5, expected_error = Error(nil)},
			{data = '6', expected = 6, expected_error = Error(nil)},
			{data = '7', expected = 7, expected_error = Error(nil)},
			{data = '8', expected = 8, expected_error = Error(nil)},
			{data = '9', expected = 9, expected_error = Error(nil)},
			{data = 'A', expected = 10, expected_error = Error(nil)},
			{data = 'B', expected = 11, expected_error = Error(nil)},
			{data = 'C', expected = 12, expected_error = Error(nil)},
			{data = 'D', expected = 13, expected_error = Error(nil)},
			{data = 'E', expected = 14, expected_error = Error(nil)},
			{data = 'F', expected = 15, expected_error = Error(nil)},
			{data = 'G', expected = 0, expected_error = .InvalidEncodedHexCharacter},
			{data = '#', expected = 0, expected_error = .InvalidEncodedHexCharacter},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			result, err := hexValueDecode(test_case.data)
			ut.compareInteger("hexValueDecode", result, test_case.expected)
			ut.compareError("hexValueDecode", err, test_case.expected_error)
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// readHexValue
		//------------------------------------------------------------
		test_cases := []struct {
			buffer:         []u8,
			expected:       rune,
			expected_error: Error,
		} {
			{buffer = []u8{}, expected = 0, expected_error = Error(nil)},
			{buffer = transmute([]u8)string("41"), expected = 0x41, expected_error = Error(nil)},
			{
				buffer = transmute([]u8)string("2600"),
				expected = 0x2600,
				expected_error = Error(nil),
			},
			{
				buffer = transmute([]u8)string("1F427"),
				expected = 0x1f427,
				expected_error = Error(nil),
			},
			{
				buffer = transmute([]u8)string("0001F427"),
				expected = 0x1f427,
				expected_error = Error(nil),
			},
			{
				buffer = transmute([]u8)string("XXXXXXXX"),
				expected = 0,
				expected_error = .InvalidEncodedHexCharacter,
			},
			// {buffer = []u8{}, expected = 0, expected_error = .InvalidBufferLength},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			result, err := readHexValue(rune, test_case.buffer)
			ut.compareInteger("readHexValue", rune(result), rune(test_case.expected))
			ut.compareError("readHexValue", err, test_case.expected_error)
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// writeHexValue
		//------------------------------------------------------------
		buffer := []u8{0, 0, 0, 0, 0, 0, 0, 0}
		//------------------------------------------------------------
		test_cases := []struct {
			code_point:     rune,
			buffer:         []u8,
			expected:       []u8,
			expected_error: Error,
		} {
			{
				code_point = 0x2600,
				buffer = buffer[:4],
				expected = transmute([]u8)string("2600"),
				expected_error = Error(nil),
			},
			{
				code_point = 0x1f427,
				buffer = buffer[:5],
				expected = transmute([]u8)string("1F427"),
				expected_error = Error(nil),
			},
			{
				code_point     = 0x11_0000,
				buffer         = buffer[:4],
				expected       = transmute([]u8)string("1F42"), // buffer should not update
				expected_error = .InvalidCodepoint,
			},
			{
				code_point     = 0x5927,
				buffer         = []u8{},
				expected       = []u8{}, // buffer should not update
				expected_error = .InvalidBufferLength,
			},
			{
				code_point     = 0x5927,
				buffer         = buffer[:3],
				expected       = transmute([]u8)string("1F4"), // buffer should not update
				expected_error = .InvalidBufferLength,
			},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			err := writeHexValue(test_case.code_point, test_case.buffer)
			ut.compareString("writeHexValue", string(test_case.buffer), string(test_case.expected))
			ut.compareError("writeHexValue", err, test_case.expected_error)
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// writeUnicodeHex4
		//------------------------------------------------------------
		buffer := []u8{0, 0, 0, 0, 0, 0}
		//------------------------------------------------------------
		test_cases := []struct {
			code_point:     rune,
			buffer:         []u8,
			expected:       []u8,
			expected_error: Error,
		} {
			{
				code_point = 0x2600,
				buffer = buffer[:],
				expected = transmute([]u8)string("\x5Cu2600"),
				expected_error = Error(nil),
			},
			{
				code_point     = 0x1_0000,
				buffer         = buffer[:],
				expected       = transmute([]u8)string("\x5Cu2600"), // buffer should not update
				expected_error = .InvalidCodepoint,
			},
			{
				code_point     = 0x5927,
				buffer         = buffer[:4],
				expected       = transmute([]u8)string("\x5Cu26"), // buffer should not update
				expected_error = .InvalidBufferLength,
			},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			err := writeUnicodeHex4(test_case.code_point, test_case.buffer)
			ut.compareString(
				"writeUnicodeHex4",
				string(test_case.buffer),
				string(test_case.expected),
			)
			ut.compareError("writeUnicodeHex4", err, test_case.expected_error)
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// writeUnicodeHex8
		//------------------------------------------------------------
		buffer := []u8{0, 0, 0, 0, 0, 0, 0, 0, 0, 0}
		//------------------------------------------------------------
		test_cases := []struct {
			code_point:     rune,
			buffer:         []u8,
			expected:       []u8,
			expected_error: Error,
		} {
			{
				code_point = 0x1f427,
				buffer = buffer[:],
				expected = transmute([]u8)string("\x5CU0001F427"),
				expected_error = Error(nil),
			},
			{
				code_point     = 0x11_0000,
				buffer         = buffer[:],
				expected       = transmute([]u8)string("\x5CU0001F427"), // buffer should not update
				expected_error = .InvalidCodepoint,
			},
			{
				code_point     = 0x5927,
				buffer         = buffer[:7],
				expected       = transmute([]u8)string("\x5CU0001F"), // buffer should not update
				expected_error = .InvalidBufferLength,
			},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			err := writeUnicodeHex8(test_case.code_point, test_case.buffer)
			ut.compareString(
				"writeUnicodeHex8",
				string(test_case.buffer),
				string(test_case.expected),
			)
			ut.compareError("writeUnicodeHex8", err, test_case.expected_error)
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// readFrom / writeTo
		//------------------------------------------------------------
		test_cases := []struct {
			index:          int,
			value:          u8,
			expected:       u8,
			expected_error: Error,
		} {
			{index = -1, value = 0, expected = 0, expected_error = .InvalidIndex},
			{index = 0, value = 0, expected = 0, expected_error = Error(nil)},
			{index = 1, value = 1, expected = 1, expected_error = Error(nil)},
			{index = 2, value = 2, expected = 2, expected_error = Error(nil)},
			{index = 3, value = 3, expected = 3, expected_error = Error(nil)},
			{index = 4, value = 0, expected = 0, expected_error = .InvalidIndex},
		}
		//------------------------------------------------------------
		data := []u8{0, 0, 0, 0}
		//------------------------------------------------------------
		for test_case in test_cases {
			//------------------------------------------------------------
			result, err := readFrom(data, test_case.index)
			//------------------------------------------------------------
			ut.compareInteger("readFrom", result, 0)
			ut.compareError("readFrom", err, test_case.expected_error)
			//------------------------------------------------------------
			err = writeTo(data, test_case.index, test_case.value)
			ut.compareError("writeTo", err, test_case.expected_error)
			//------------------------------------------------------------
			result, err = readFrom(data, test_case.index)
			//------------------------------------------------------------
			ut.compareInteger("readFrom", result, test_case.expected)
			ut.compareError("readFrom", err, test_case.expected_error)
			//------------------------------------------------------------
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// bufferRange / readFromBuffer / writeToBuffer
		//------------------------------------------------------------
		source := []u8{0, 1, 2, 3}
		target := []u8{0, 0, 0, 0}
		//------------------------------------------------------------
		result, err := bufferRange(source, 0, 4)
		ut.compareInteger("bufferRange", result[0], 0)
		ut.compareInteger("bufferRange", result[1], 1)
		ut.compareInteger("bufferRange", result[2], 2)
		ut.compareInteger("bufferRange", result[3], 3)
		ut.compareError("bufferRange", err, Error(nil))
		//------------------------------------------------------------
		err = writeToBuffer(source, 0, target, 0, 4)
		ut.compareError("writeToBuffer", err, Error(nil))
		//------------------------------------------------------------
		result, err = readFromBuffer(target, 0, 4)
		ut.compareBytes("writeToBuffer/readFromBuffer", result, source)
		ut.compareError("writeToBuffer/readFromBuffer", err, Error(nil))
		//------------------------------------------------------------
		err = writeToBuffer(source, -1, target, 0, 0)
		ut.compareError("writeToBuffer", err, .InvalidIndex)
		err = writeToBuffer(source, 4, target, 0, 0)
		ut.compareError("writeToBuffer", err, .InvalidIndex)
		err = writeToBuffer(source, 0, target, -1, 0)
		ut.compareError("writeToBuffer", err, .InvalidIndex)
		err = writeToBuffer(source, 0, target, 4, 0)
		ut.compareError("writeToBuffer", err, .InvalidIndex)
		err = writeToBuffer(source, 0, target, 0, -1)
		ut.compareError("writeToBuffer", err, .InvalidBufferLength)
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// envUnescapeLength
		//------------------------------------------------------------
		test_cases := []struct {
			data:           string,
			expected:       int,
			expected_error: Error,
		} {
			{data = "", expected = 0, expected_error = Error(nil)},
			{data = "ABCD", expected = 4, expected_error = Error(nil)},
			{
				data = "\x5Ca\x5Cb\x5Ct\x5Cn\x5Cv\x5Cf\x5Cr\x5Ce\x5C\x22\x5C\x27\x5C\x5C",
				expected = 11,
				expected_error = Error(nil),
			},
			{data = "\x5Cu0000\x5Cu007F", expected = 2, expected_error = Error(nil)},
			{data = "\x5Cu00A3", expected = 2, expected_error = Error(nil)},
			{data = "\x5Cu2600", expected = 3, expected_error = Error(nil)},
			{data = "\x5CuD83D\x5CuDC27", expected = 4, expected_error = Error(nil)},
			{data = "\x5CU0001F427", expected = 4, expected_error = Error(nil)},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			//------------------------------------------------------------
			result, err := envUnescapeLength(test_case.data)
			ut.compareInteger("envUnescapeLength", result, test_case.expected)
			ut.compareError("envUnescapeLength", err, test_case.expected_error)
			//------------------------------------------------------------
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// envEscape
		//------------------------------------------------------------
		test_cases := []struct {
			data:           string,
			expected:       string,
			expected_error: Error,
		} {
			{data = "", expected = "", expected_error = Error(nil)},
			{data = "ABCD", expected = "ABCD", expected_error = Error(nil)},
			{
				data = "\x07\x08\x09\x0A\x0C\x0D\x1B\x22\x27\x5C",
				expected = "\x5Ca\x5Cb\x5Ct\x5Cn\x5Cf\x5Cr\x5Ce\x5C\x22\x5C\x27\x5C\x5C",
				expected_error = Error(nil),
			},
			{data = "\x00\x7F", expected = "\x5Cu0000\x5Cu007F", expected_error = Error(nil)},
			{data = "\u2600", expected = "\x5Cu2600", expected_error = Error(nil)},
			// {data = "\U0001F427", expected = "\x5CuD83D\x5CuDC27", expected_error = Error(nil)},
			{data = "\U0001F427", expected = "\x5CU0001F427", expected_error = Error(nil)},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			//------------------------------------------------------------
			result, err := envEscape(test_case.data)
			defer delete(result)
			ut.compareString("envEscape", result, test_case.expected)
			ut.compareError("envEscape", err, test_case.expected_error)
			//------------------------------------------------------------
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// envUnescape
		//------------------------------------------------------------
		test_cases := []struct {
			data:           string,
			expected:       string,
			expected_error: Error,
		} {
			{data = "", expected = "", expected_error = Error(nil)},
			{data = "ABCD", expected = "ABCD", expected_error = Error(nil)},
			{
				data = "\x5Ca\x5Cb\x5Ct\x5Cn\x5Cv\x5Cf\x5Cr\x5Ce\x5C\x22\x5C\x27\x5C\x5C",
				expected = "\x07\x08\x09\x0A\x0B\x0C\x0D\x1B\x22\x27\x5C",
				expected_error = Error(nil),
			},
			{data = "\x5Cu0000\x5Cu007F", expected = "\x00\x7F", expected_error = Error(nil)},
			{data = "\x5Cu2600", expected = "\u2600", expected_error = Error(nil)},
			{data = "\x5CuD83D\x5CuDC27", expected = "\U0001F427", expected_error = Error(nil)},
			{data = "\x5CU0001F427", expected = "\U0001F427", expected_error = Error(nil)},
		}
		//------------------------------------------------------------
		for test_case in test_cases {
			//------------------------------------------------------------
			result, err := envUnescape(test_case.data)
			defer delete(result)
			ut.compareString("envUnescape", result, test_case.expected)
			ut.compareError("envUnescape", err, test_case.expected_error)
			//------------------------------------------------------------
		}
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// writeFile
		//------------------------------------------------------------
		filepath := "test_file"
		data := `
		# Comment
		; Comment
		HOST = "127.0.0.1"
		PORT = 42
		UNICODE = "\U0001F427"
		`
		//------------------------------------------------------------
		err := writeFile(filepath, data)
		ut.compareError("writeFile", err, nil)
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// readFile
		//------------------------------------------------------------
		filepath := "MADE_UP_FILENAME_382yf8ercdvdcx89cd"
		//------------------------------------------------------------
		data, err := readFile(filepath)
		ut.compareString("readFile", data, "")
		ut.compareBool("readFile", err != nil, true)
		//------------------------------------------------------------
		filepath = "test_file"
		//------------------------------------------------------------
		data, err = readFile(filepath)
		defer delete(data)
		ut.stringContains("readFile", data, "HOST")
		ut.stringContains("readFile", data, "PORT")
		ut.stringContains("readFile", data, "UNICODE")
		ut.compareError("readFile", err, nil)
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// parseEnvFile
		//------------------------------------------------------------
		filepath := "test_file"
		//------------------------------------------------------------
		env_map, err := parseEnvFile(filepath, {unescape = true})
		ut.compareString("parseEnvString", env_map["HOST"], "127.0.0.1")
		ut.compareString("parseEnvString", env_map["PORT"], "42")
		ut.compareString("parseEnvString", env_map["UNICODE"], "\U0001F427")
		ut.compareError("parseEnvFile", err, nil)
		//------------------------------------------------------------
		destroyEnvMap(&env_map)
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// parseEnvString
		//------------------------------------------------------------
		env_string: string = `
		HOST = "127.0.0.1
		PORT = 42
		`
		//------------------------------------------------------------
		env_map, err := parseEnvString(env_string, {print_errors = false})
		//------------------------------------------------------------
		ut.compareError("parseEnvString", err, .InvalidValue)
		ut.compareString("parseEnvString", env_map["HOST"], "")
		ut.compareString("parseEnvString", env_map["PORT"], "")
		//------------------------------------------------------------
		destroyEnvMap(&env_map)
		//------------------------------------------------------------
		env_map, err = parseEnvString(env_string, {print_errors = false, ignore_errors = true})
		//------------------------------------------------------------
		ut.compareError("parseEnvString", err, .InvalidValue)
		ut.compareString("parseEnvString", env_map["HOST"], "")
		ut.compareString("parseEnvString", env_map["PORT"], "42")
		//------------------------------------------------------------
		destroyEnvMap(&env_map)
		//------------------------------------------------------------
	}
	//--------------------------------------------------------------------------------
	{
		//------------------------------------------------------------
		// parseEnvString
		//------------------------------------------------------------
		env_string: string = `
		# Comment
		; Comment
		HOST = "127.0.0.1"
		PORT = 42
		UNICODE = "\U0001F427"
		`
		//------------------------------------------------------------
		env_map, err := parseEnvString(env_string, {})
		//------------------------------------------------------------
		ut.compareError("parseEnvString", err, nil)
		//------------------------------------------------------------
		ut.compareString("parseEnvString", env_map["HOST"], "127.0.0.1")
		ut.compareString("parseEnvString", env_map["PORT"], "42")
		ut.compareString("parseEnvString", env_map["UNICODE"], "\x5CU0001F427")
		//------------------------------------------------------------
		destroyEnvMap(&env_map)
		//------------------------------------------------------------
		env_map, err = parseEnvString(env_string, {unescape = true})
		//------------------------------------------------------------
		ut.compareString("parseEnvString", env_map["HOST"], "127.0.0.1")
		ut.compareString("parseEnvString", env_map["PORT"], "42")
		ut.compareString("parseEnvString", env_map["UNICODE"], "\U0001F427")
		//------------------------------------------------------------
		destroyEnvMap(&env_map)
		//------------------------------------------------------------
	}
	//------------------------------------------------------------
	ut.printSummary()
	//------------------------------------------------------------
}
//--------------------------------------------------------------------------------
