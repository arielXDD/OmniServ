package auth

import "testing"

func TestValidEmployeePIN(t *testing.T) {
	for pin, ok := range map[string]bool{
		"4821": true, "902718": true, "13579": true,
		"1234": false, "0000": false, "9876": false, "7890": false, "123": false,
		"123456789": false, "12a4": false, "": false, "5555555": false,
	} {
		if got := validEmployeePIN(pin) == ""; got != ok {
			t.Errorf("PIN %q: válido=%v, se esperaba %v", pin, got, ok)
		}
	}
}
