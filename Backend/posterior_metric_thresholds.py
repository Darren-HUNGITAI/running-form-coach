"""Synthetic non-clinical thresholds used by the public demo.

These round-number defaults exist only to exercise the scoring pipeline.  They
are not validated recommendations and should be replaced by an application's
own reviewed configuration before real-world use.
"""


PELVIC_SIDE_DIFFERENCE_DEG = 5.0
PERSISTENCE_RATIO = 0.50
TRUNK_WARNING = 0.10
TRUNK_CRITICAL = 0.20
