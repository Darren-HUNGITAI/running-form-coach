import unittest

from video_trim import AnalysisWindow, analysis_frame_window, validate_analysis_window


class ValidateAnalysisWindowTests(unittest.TestCase):
    def test_frame_window_uses_full_thirty_second_selection_at_fractional_fps(self):
        frame_window = analysis_frame_window(
            AnalysisWindow(start_seconds=5, end_seconds=35),
            fps=29.97,
            max_duration_seconds=30,
        )

        self.assertEqual(frame_window.start_frame, 150)
        self.assertEqual(frame_window.frame_count, 899)

    def test_long_source_accepts_a_thirty_second_window(self):
        window = validate_analysis_window(
            source_duration_seconds=45,
            trim_start_seconds=5,
            trim_end_seconds=35,
        )

        self.assertEqual(window.start_seconds, 5)
        self.assertEqual(window.end_seconds, 35)
        self.assertEqual(window.duration_seconds, 30)

    def test_source_shorter_than_ten_seconds_is_rejected(self):
        with self.assertRaisesRegex(ValueError, "原始影片長度至少需要 10 秒"):
            validate_analysis_window(
                source_duration_seconds=9,
                trim_start_seconds=0,
                trim_end_seconds=9,
            )

    def test_selected_window_must_be_between_ten_and_thirty_seconds(self):
        for end_seconds in (9, 31):
            with self.subTest(end_seconds=end_seconds):
                with self.assertRaisesRegex(ValueError, "裁切片段長度需介於 10 至 30 秒"):
                    validate_analysis_window(
                        source_duration_seconds=45,
                        trim_start_seconds=0,
                        trim_end_seconds=end_seconds,
                    )

    def test_selected_window_must_stay_inside_the_source(self):
        with self.assertRaisesRegex(ValueError, "裁切結束時間不可超過原始影片長度"):
            validate_analysis_window(
                source_duration_seconds=45,
                trim_start_seconds=30,
                trim_end_seconds=50,
            )


if __name__ == "__main__":
    unittest.main()
