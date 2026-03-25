# iOS Tennis Motion Analysis (MVP)

## Goal
Record a short tennis swing video on iPhone and upload to OpenClaw for analysis.
Output: key action tips + evaluation score (English).

## Config
- OpenClaw gateway: http://192.168.0.134:18789
- Target iOS: 26.3 (as provided)
- Video length: 10s (default)

## Planned MVP flow
1) Record 5–15s video
2) Upload to backend
3) Backend runs pose estimation + rule scoring
4) Return tips + score

## Repo layout (planned)
```
ios/           # SwiftUI app (record + upload + results)
server/        # Analysis service (pose + scoring)
```
