package billing

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"testing"
)

func TestVerifyWebhookSignature(t *testing.T) {
	secret := "secreto-de-prueba"
	dataID := "123456"
	requestID := "req-1"
	ts := "1700000000"
	manifest := "id:" + dataID + ";request-id:" + requestID + ";ts:" + ts + ";"
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(manifest))
	sig := "ts=" + ts + ",v1=" + hex.EncodeToString(mac.Sum(nil))

	if !VerifyWebhookSignature(secret, dataID, requestID, sig) {
		t.Fatal("la firma válida se rechazó")
	}
	if VerifyWebhookSignature(secret, dataID, requestID, "ts=1700000000,v1=00") {
		t.Fatal("una firma alterada pasó")
	}
	if VerifyWebhookSignature("", dataID, requestID, sig) {
		t.Fatal("sin secreto no debe pasar")
	}

	alpha := "AbC-99"
	manifest = "id:" + "abc-99" + ";request-id:" + requestID + ";ts:" + ts + ";"
	mac = hmac.New(sha256.New, []byte(secret))
	mac.Write([]byte(manifest))
	sig = "ts=" + ts + ",v1=" + hex.EncodeToString(mac.Sum(nil))
	if !VerifyWebhookSignature(secret, alpha, requestID, sig) {
		t.Fatal("el id alfanumérico debe compararse en minúsculas")
	}
}
