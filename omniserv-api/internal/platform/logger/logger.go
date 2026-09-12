package logger

import (
	"go.uber.org/zap"
	"go.uber.org/zap/zapcore"
)

// New inicializa un logger estructurado con Zap.
// En desarrollo usa formato legible (console); en producción usa JSON.
func New(level, format string) (*zap.Logger, error) {
	var zapLevel zapcore.Level
	if err := zapLevel.UnmarshalText([]byte(level)); err != nil {
		zapLevel = zapcore.InfoLevel
	}

	var cfg zap.Config
	if format == "console" {
		cfg = zap.NewDevelopmentConfig()
		cfg.EncoderConfig.EncodeLevel = zapcore.CapitalColorLevelEncoder
	} else {
		cfg = zap.NewProductionConfig()
	}

	cfg.Level = zap.NewAtomicLevelAt(zapLevel)

	logger, err := cfg.Build(
		zap.AddCallerSkip(0),
	)
	if err != nil {
		return nil, err
	}

	return logger, nil
}

// FromContext devuelve el logger de un contexto o uno sin-ops si no hay.
// Se usa en handlers para incluir request_id y tenant_id en cada log.
func FromContext(log *zap.Logger, fields ...zap.Field) *zap.Logger {
	return log.With(fields...)
}
