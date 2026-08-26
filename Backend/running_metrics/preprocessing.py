"""Preprocessing extension points for landmark data.

TODO: Add interpolation and smoothing once real video landmark traces are
available for calibration.
"""


def clean_landmark_payload(payload: dict) -> dict:
    """Return the payload unchanged for the JSON-first MVP."""
    return payload
