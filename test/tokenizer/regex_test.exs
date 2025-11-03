defmodule ExNlp.Tokenizer.RegexTest do
  use ExUnit.Case
  doctest ExNlp.Tokenizer.Regex

  alias ExNlp.Tokenizer.Regex

  describe "tokenize/2" do
    test "tokenizes with regex pattern" do
      tokens = Regex.tokenize("Hello123 world456", ~r/\w+/)

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello123"
      assert Enum.at(tokens, 1).text == "world456"
    end

    test "accepts string pattern" do
      tokens = Regex.tokenize("abc def ghi", "[a-c]+")

      assert length(tokens) == 1
      assert Enum.at(tokens, 0).text == "abc"
    end

    test "tracks offsets correctly" do
      tokens = Regex.tokenize("abc def", ~r/\w+/)

      assert Enum.at(tokens, 0).start_offset == 0
      assert Enum.at(tokens, 0).end_offset == 3
      assert Enum.at(tokens, 1).start_offset == 4
      assert Enum.at(tokens, 1).end_offset == 7
    end

    test "handles non-matching pattern" do
      tokens = Regex.tokenize("abc def", ~r/\d+/)
      assert tokens == []
    end

    test "handles empty string" do
      tokens = Regex.tokenize("", ~r/\w+/)
      assert tokens == []
    end

    test "handles multiple matches" do
      tokens = Regex.tokenize("a1 b2 c3", ~r/\d+/)

      assert length(tokens) == 3
      assert Enum.at(tokens, 0).text == "1"
      assert Enum.at(tokens, 1).text == "2"
      assert Enum.at(tokens, 2).text == "3"
    end

    test "handles overlapping matches correctly" do
      tokens = Regex.tokenize("aaa", ~r/a+/)

      # Should match the entire "aaa" as one token
      assert length(tokens) == 1
      assert Enum.at(tokens, 0).text == "aaa"
    end
  end

  describe "span_tokenize/2" do
    test "returns spans for regex matches" do
      spans = Regex.span_tokenize("abc def", ~r/\w+/)

      assert spans == [{0, 3}, {4, 7}]
    end
  end
end
