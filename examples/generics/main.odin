package main

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:testing"

//------------------------------------------------------------

DAYS: [8]string = {
	"Invalid Index",
	"Monday",
	"Tuesday",
	"Wednesday",
	"Thursday",
	"Friday",
	"Saturday",
	"Sunday",
}

//------------------------------------------------------------

safeArrayValue :: proc(array: [$N]$T, index: int) -> T {
	return index >= 0 && index < N ? array[index] : T{}
}

@(test)
safeArrayValue_test :: proc(t: ^testing.T) {
	testing.expect_value(t, safeArrayValue(DAYS, 0), "Invalid Index")
	testing.expect_value(t, safeArrayValue(DAYS, 1), "Monday")
	testing.expect_value(t, safeArrayValue(DAYS, 2), "Tuesday")
	testing.expect_value(t, safeArrayValue(DAYS, 3), "Wednesday")
	testing.expect_value(t, safeArrayValue(DAYS, 4), "Thursday")
	testing.expect_value(t, safeArrayValue(DAYS, 5), "Friday")
	testing.expect_value(t, safeArrayValue(DAYS, 6), "Saturday")
	testing.expect_value(t, safeArrayValue(DAYS, 7), "Sunday")
	testing.expect_value(t, safeArrayValue(DAYS, 8), "")
	testing.expect_value(t, safeArrayValue(DAYS, 9999), "")
}

//------------------------------------------------------------

safeSliceValue :: proc(slice: []$T, index: int) -> T {
	return index >= 0 && index < len(slice) ? slice[index] : T{}
}

@(test)
safeSliceValue_test :: proc(t: ^testing.T) {
	testing.expect_value(t, safeSliceValue(DAYS[:], 0), "Invalid Index")
	testing.expect_value(t, safeSliceValue(DAYS[:], 1), "Monday")
	testing.expect_value(t, safeSliceValue(DAYS[:], 2), "Tuesday")
	testing.expect_value(t, safeSliceValue(DAYS[:], 3), "Wednesday")
	testing.expect_value(t, safeSliceValue(DAYS[:], 4), "Thursday")
	testing.expect_value(t, safeSliceValue(DAYS[:], 5), "Friday")
	testing.expect_value(t, safeSliceValue(DAYS[:], 6), "Saturday")
	testing.expect_value(t, safeSliceValue(DAYS[:], 7), "Sunday")
	testing.expect_value(t, safeSliceValue(DAYS[:], 8), "")
	testing.expect_value(t, safeSliceValue(DAYS[:], 9999), "")
}

//------------------------------------------------------------

main :: proc() {
	fmt.printfln("%s: main function", filepath.base(os.args[0]))
}

//------------------------------------------------------------
