# Local pose models

Pose Landmarker model bundles are intentionally not committed to this repository. Download compatible model files from an official MediaPipe source, review the applicable model terms, and place them in this directory only for local development.

The current pipeline expects:

| Local filename | Upstream variant used during development | SHA-256 integrity reference |
| --- | --- | --- |
| `pose_landmarker_full.task` | Pose Landmarker Heavy bundle | `64437AF838A65D18E5BA7A0D39B465540069BC8AAE8308DE3E318AAD31FCBC7B` |
| `rear_pose_landmarker_full.task` | Pose Landmarker Full bundle | `4EAA5EB7A98365221087693FCC286334CF0858E2EB6E15B506AA4A7ECDCEC4AD` |

The local filenames are compatibility names; the upstream variant column is authoritative. Verify any download before use:

```powershell
Get-FileHash .\pose_landmarker_full.task -Algorithm SHA256
Get-FileHash .\rear_pose_landmarker_full.task -Algorithm SHA256
```

Do not commit downloaded model binaries. If an upstream model changes, validate compatibility and update the expected hash deliberately.
