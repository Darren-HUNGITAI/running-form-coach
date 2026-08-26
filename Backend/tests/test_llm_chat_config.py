import os
from unittest.mock import patch

import pytest

from services.llm_chat import _post_chat_completion


def test_missing_llm_configuration_disables_remote_calls() -> None:
    with (
        patch.dict(
            os.environ,
            {"LLM_API_URL": "", "LLM_MODEL": "", "LLM_API_KEY": ""},
            clear=False,
        ),
        patch("services.llm_chat.urlopen") as urlopen,
    ):
        with pytest.raises(RuntimeError, match="LLM service is disabled"):
            _post_chat_completion([{"role": "user", "content": "hello"}])

    urlopen.assert_not_called()
