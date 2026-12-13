# Roadmap

xcpulse se construye tarjeta a tarjeta. Cada milestone deja algo que ya puedes usar.

## M0 Arranque

**Objetivo:** Paquete SwiftPM que compila e instala `xcpulse`.

**Al terminar sabrás:** SwiftPM, ArgumentParser, Makefile, swift-format.

**Criterio de salida:** `xcpulse --version` imprime `0.1.0-dev` desde `~/.local/bin`.

## M1 Leer builds de Xcode

**Objetivo:** Leer los builds que Xcode deja en DerivedData.

**Al terminar sabrás:** Codable, PropertyListDecoder, FileManager, Swift Testing, fixtures.

**Criterio de salida:** `xcpulse builds scan` lista tus builds reales.

## M2 Historial

**Objetivo:** Guardar cada build una sola vez y consultarlo.

**Al terminar sabrás:** JSONL, deduplicación, filtros, tests con directorios temporales.

**Criterio de salida:** `xcpulse builds sync` dos veces no duplica y `builds list` muestra el historial.

## M3 Estadística

**Objetivo:** Saber cuánto esperas a Xcode y si un esquema empeora.

**Al terminar sabrás:** Mediana, percentiles, Calendar, ventanas temporales.

**Criterio de salida:** `xcpulse builds today` y `builds compare` funcionan con tu historial.

## M4 Automatizar

**Objetivo:** Capturar builds sin acordarte.

**Al terminar sabrás:** launchd, Process, flock.

**Criterio de salida:** `xcpulse agent install` y, 10 minutos después, hay builds nuevos sin ejecutar nada.

## M5 Tamaño de app

**Objetivo:** Ver cómo crece la app y por qué.

**Al terminar sabrás:** Recorrer bundles, genéricos, zips, diffs.

**Criterio de salida:** `xcpulse size diff` muestra los componentes que más crecen.

## M6 Simulador

**Objetivo:** Atajos diarios de `simctl` con favoritos.

**Al terminar sabrás:** Inyección de dependencias con protocolos, señales, config JSON.

**Criterio de salida:** `xcpulse sim open home` abre un deep link favorito.

## M7 Barra de menú

**Objetivo:** Ver el día en la barra de menú.

**Al terminar sabrás:** SwiftUI MenuBarExtra, Observation, concurrencia, SMAppService.

**Criterio de salida:** La app arranca al iniciar sesión y muestra el tiempo de build de hoy.

## M8 Release

**Objetivo:** Publicar v0.1.0.

**Al terminar sabrás:** Versionado semántico, tags, releases.

**Criterio de salida:** `xcpulse --version` imprime `0.1.0`.
