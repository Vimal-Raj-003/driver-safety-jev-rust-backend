# Human Sleep Signal, Pre-Sleep Behaviour & Image Processing Mode — Test & Analysis Report

- **Test Suite Script:** `mobile-app-project/sleep_vision_test_suite.py` (OpenCV 5.0.0 + NumPy 2.5.3)
- **Backend Rule Verification Script:** `mobile-app-project/test_rust_sleep_integration.py`
- **Raw Metrics JSON:** `mobile-app-project/reports/sleep_vision_test_results.json` & `rust_backend_integration_results.json`
- **Visual Output Grids:** `mobile-app-project/reports/vision_modes_comparison_grid.png` & `sleep_behaviors_5stage_analysis.png`

## 1. Human Sleep Signals & Pre-Sleep Behaviours Analysed
1. **Eyelid Aperture (`EAR`)**: Normal awake `0.28 - 0.46`; Drowsy droop `< 0.20`; Microsleep closed `< 0.15`.
2. **Slow Heavy Blink & `PERCLOS`**: Percentage of frames in a rolling window where eyes are >= 80% closed (`EAR < 0.20`). Normal `< 10%`; Heavy Drowsiness `>= 35%`.
3. **Frequent Yawning (`MAR` - Mouth Aspect Ratio)**: `MAR >= 0.50` sustained for `>= 1.8s` accompanied by eye squinting (`EAR ~ 0.22 - 0.26`).
4. **Head Nodding (`Head Pitch`)**: Downward pitch drop `<= -14 deg` (neck muscle relaxation) escalating to `<= -20 deg` during microsleep.
5. **Continuous Eye Closure Duration**: `>= 1.0s` (Peak Night `23:00-05:00` or High Speed `>= 75 km/h`), `>= 1.2s` (Night Strict), `>= 2.5s` (Daytime) -> triggers Loud Siren + `8s / 15s` Auto-112 SOS countdown.

## 2. OpenCV 5.0 Vision Mode Benchmark Summary
- **`raw_unprocessed` (`4.0 lux` Dark Cabin)**: FAILED (`Measured EAR = 0.233` vs Ground-Truth `0.038`, `CNR = 9.19 dB`). Low-light CMOS noise created false open-eye contours.
- **`night_vision_fill_light` (`4.0 lux` + Screen Warm Fill + Gamma 0.42 + CLAHE 3.5 + Unsharp)**: PASSED (`Measured EAR = 0.053`, `EyeProb = 0.02`, `CNR = 15.42 dB`, `5.64 ms / 177 FPS`).
- **`day_normal` under Headlight Glare (`24.0 lux` + Glare)**: FAILED (`Measured EAR = 0.525`, `EyeProb = 0.99`). Oncoming headlight reflection over the closed eye fooled normal mode into reporting wide-open eyes.
- **`hud_low_glare` (`24.0 lux` + Specular Glare Clamp + Bilateral + Gamma 0.78)**: PASSED (`Measured EAR = 0.138`, `CNR = 23.57 dB`, `7.38 ms / 135 FPS`).

## 3. 5-Stage Temporal Sleep Progression Results (90 Frames / 3.0s @ 30 FPS)
- **Stage 1 (Alert / Awake @ 135 lux, 10:00)**: `Mean EAR = 0.460`, `1 normal blink (0.17s)`, `PERCLOS = 5.6%`, `Pitch = 0.0 deg`, `Fatigue = 8%` -> `SAFE & ALERT`.
- **Stage 2 (Early Pre-Sleep @ 34 lux, 18:00)**: `Mean EAR = 0.366`, `Pitch = -3.8 deg` -> Backend transitions to `night_strict` (`1.2s` eye alarm, `120s` dead-zone watchdog).
- **Stage 3 (Frequent Yawning @ 12 lux, 21:00)**: `Peak MAR = 0.725` sustained `2.40s` + squinting `EAR = 0.262`, `Fatigue = 41%` -> `PRE-SLEEP YAWN ALERT`.
- **Stage 4 (Heavy Droop & Head Nod @ 7.5 lux, 23:00)**: `PERCLOS = 57.8%`, `Closure = 0.87s`, `Pitch = -16.7 deg`, `Fatigue = 83%` -> `PEAK NIGHT SAFETY MODE + HIGH DROWSINESS WARNING`.
- **Stage 5 (Microsleep Unresponsive @ 4.5 lux, 01:00, 84 km/h)**: `PERCLOS = 100%`, `Closure = 3.00s (>= 1.0s)`, `Pitch = -21.9 deg`, `Fatigue = 99%` -> `NIGHT OVERSPEED + CRITICAL SIREN + 8s AUTO-112 SOS ESCALATION`.
