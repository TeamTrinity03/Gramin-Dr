# Implementation Plan - Fix AI Connection Issues

The user is reporting that the AI scan is stuck at 99%. This usually indicates a connection failure between the Flutter app and the backend AI server, or a timeout that isn't being handled gracefully in the UI.

## User Review Required

> [!IMPORTANT]
> - If you are using an **Android Emulator**, `localhost` points to the emulator itself. I will update the code to automatically use `10.0.2.2` (the host machine's IP) when running on Android.
> - If you are using a **Physical Android Device**, you must use your computer's actual local IP address (e.g., `192.168.1.10`) instead of `localhost`.

## Proposed Changes

### [Constants & Config]

#### [MODIFY] [lib/core/constants.dart](file:///D:/gramin_vaidya/lib/core/constants.dart)
- Update `AppConfig.aiApiUrl` to intelligently detect the platform.
- If running on Android and `localhost` is detected, swap it for `10.0.2.2` to ensure the emulator can reach the host machine.

### [AI Service]

#### [MODIFY] [lib/ai_service.dart](file:///D:/gramin_vaidya/lib/ai_service.dart)
- Add more detailed logging to `askAI` to track the request lifecycle (Request started, URL, Payload size, Response status).
- Reduce the timeout from 45s to 30s to provide faster feedback when a connection is failing.

### [Backend Server]

#### [MODIFY] [ai_server/main.py](file:///D:/gramin_vaidya/ai_server/main.py)
- Add print statements to the `/ask` endpoint so you can see in your CMD window when a request is received.
- Add error logging for Groq and Gemini API calls to identify if the keys are missing or invalid.

## Verification Plan

### Manual Verification
1.  Check the server terminal (CMD) to see if "Request received" is printed when the scan starts.
2.  Check the Flutter debug console for AI-related log messages (URL being used, exceptions caught).
3.  Verify that if the request fails, the app now shows an error message instead of staying stuck at 99%.
