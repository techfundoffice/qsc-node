package keystore

// QSC internal review regression test (QSC-UP-03): malformed or hostile KDF
// parameters in a keystore file must return an error, never panic or run an
// unbounded Argon2id computation.

import (
	"os"
	"testing"
)

func TestQSCKeystoreKDFBounds(t *testing.T) {
	salt := "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
	base := func() map[string]any {
		return map[string]any{"salt": salt, "dklen": float64(32), "t": float64(1), "m": float64(64), "p": float64(1)}
	}
	cases := map[string]func(m map[string]any){
		"t=0":          func(m map[string]any) { m["t"] = float64(0) },
		"p=0":          func(m map[string]any) { m["p"] = float64(0) },
		"huge m":       func(m map[string]any) { m["m"] = float64(1 << 31) },
		"huge t":       func(m map[string]any) { m["t"] = float64(1 << 30) },
		"dklen=4":      func(m map[string]any) { m["dklen"] = float64(4) },
		"salt not str": func(m map[string]any) { m["salt"] = float64(1) },
		"salt missing": func(m map[string]any) { delete(m, "salt") },
		"t string":     func(m map[string]any) { m["t"] = "8" },
		"t missing":    func(m map[string]any) { delete(m, "t") },
		"t fractional": func(m map[string]any) { m["t"] = 1.5 },
		"negative m":   func(m map[string]any) { m["m"] = float64(-1) },
		"short salt":   func(m map[string]any) { m["salt"] = "0001" },
	}
	for name, mutate := range cases {
		// Before-fix runs skip the resource-exhaustion cases: unpatched code would
		// really try to allocate terabytes or loop for hours.
		if os.Getenv("QSC_BEFORE") != "" && (name == "huge m" || name == "huge t") {
			continue
		}
		params := base()
		mutate(params)
		cj := CryptoJSON{KDF: keyHeaderKDF, KDFParams: params}
		func() {
			defer func() {
				if r := recover(); r != nil {
					t.Errorf("%s: panicked: %v", name, r)
				}
			}()
			if _, err := getKDFKey(cj, "pw"); err == nil {
				t.Errorf("%s: expected error", name)
			}
		}()
	}
	// Valid parameters still derive a 32-byte key.
	k, err := getKDFKey(CryptoJSON{KDF: keyHeaderKDF, KDFParams: base()}, "pw")
	if err != nil || len(k) != 32 {
		t.Fatalf("valid params: %v len %d", err, len(k))
	}
	if _, err := getKDFKey(CryptoJSON{KDF: "scrypt", KDFParams: base()}, "pw"); err == nil {
		t.Fatal("unsupported KDF accepted")
	}
}
