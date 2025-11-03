defmodule ExNlp.Tokenizer.NgramTest do
  use ExUnit.Case
  doctest ExNlp.Tokenizer.Ngram

  alias ExNlp.Tokenizer.Ngram

  describe "tokenize/3" do
    test "generates character n-grams" do
      tokens = Ngram.tokenize("hello", 2, 2)

      assert length(tokens) == 4
      assert Enum.at(tokens, 0).text == "he"
      assert Enum.at(tokens, 1).text == "el"
      assert Enum.at(tokens, 2).text == "ll"
      assert Enum.at(tokens, 3).text == "lo"
    end

    test "generates multiple n-gram sizes" do
      tokens = Ngram.tokenize("hello", 2, 3)

      assert length(tokens) >= 4

      # Check that we have both 2-grams and 3-grams
      ngram_lengths = Enum.map(tokens, fn t -> String.length(t.text) end)
      assert 2 in ngram_lengths
      assert 3 in ngram_lengths
    end

    test "handles short text" do
      tokens = Ngram.tokenize("hi", 2, 3)

      # Should only generate 2-grams since text is too short for 3-grams
      assert length(tokens) == 1
      assert Enum.at(tokens, 0).text == "hi"
      assert Enum.at(tokens, 0).position == 0
    end

    test "handles text shorter than min_gram" do
      tokens = Ngram.tokenize("h", 2, 3)
      assert tokens == []
    end

    test "handles empty string" do
      tokens = Ngram.tokenize("", 2, 3)
      assert tokens == []
    end

    test "defaults to min_gram=2, max_gram=3" do
      tokens = Ngram.tokenize("hello")

      assert length(tokens) > 4
      ngram_lengths = Enum.map(tokens, fn t -> String.length(t.text) end)
      assert 2 in ngram_lengths
      assert 3 in ngram_lengths
    end

    test "tracks positions correctly" do
      tokens = Ngram.tokenize("abc", 1, 1)

      positions = Enum.map(tokens, fn t -> t.position end)
      assert positions == [0, 1, 2]
    end

    test "handles unicode graphemes" do
      tokens = Ngram.tokenize("世界", 1, 1)

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "世"
      assert Enum.at(tokens, 1).text == "界"
    end
  end

  describe "span_tokenize/3" do
    test "returns spans for n-grams" do
      spans = Ngram.span_tokenize("hello", 2, 2)

      assert length(spans) == 4
      assert is_list(spans)
      assert List.first(spans) |> is_tuple()
    end
  end
end
