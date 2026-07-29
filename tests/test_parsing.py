from src.ingestion.parsing import parse_skill_list, parse_skill_type_dict


class TestParseSkillList:
    def test_valid_list(self):
        assert parse_skill_list("['python', 'sql', 'aws']") == ["python", "sql", "aws"]

    def test_nan_returns_empty_list(self):
        assert parse_skill_list(float("nan")) == []

    def test_none_returns_empty_list(self):
        assert parse_skill_list(None) == []

    def test_malformed_string_returns_empty_list(self):
        assert parse_skill_list("['python', 'sql") == []

    def test_unexpected_type_returns_empty_list(self):
        assert parse_skill_list("5") == []


class TestParseSkillTypeDict:
    def test_valid_dict(self):
        raw = "{'programming': ['python', 'sql'], 'cloud': ['aws']}"
        assert parse_skill_type_dict(raw) == {
            "programming": ["python", "sql"],
            "cloud": ["aws"],
        }

    def test_nan_returns_empty_dict(self):
        assert parse_skill_type_dict(float("nan")) == {}

    def test_none_returns_empty_dict(self):
        assert parse_skill_type_dict(None) == {}

    def test_malformed_string_returns_empty_dict(self):
        assert parse_skill_type_dict("{'programming': ['python'") == {}

    def test_unexpected_type_returns_empty_dict(self):
        assert parse_skill_type_dict("['python']") == {}
