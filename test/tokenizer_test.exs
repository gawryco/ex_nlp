defmodule ExNlp.TokenizerTest do
  use ExUnit.Case
  doctest ExNlp.Tokenizer

  describe "standard tokenizer" do
    test "tokenizes basic text" do
      tokens = ExNlp.Tokenizer.standard("Hello world")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 0).position == 0
      assert Enum.at(tokens, 1).text == "world"
      assert Enum.at(tokens, 1).position == 1
    end

    test "preserves original case" do
      tokens = ExNlp.Tokenizer.standard("Hello WORLD")

      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "WORLD"
    end

    test "splits on punctuation" do
      tokens = ExNlp.Tokenizer.standard("Hello, world!")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
    end

    test "handles multiple spaces" do
      tokens = ExNlp.Tokenizer.standard("Hello    world")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
    end

    test "handles empty string" do
      tokens = ExNlp.Tokenizer.standard("")
      assert tokens == []
    end

    test "handles whitespace-only string" do
      tokens = ExNlp.Tokenizer.standard("   ")
      assert tokens == []
    end

    test "tracks offsets correctly" do
      tokens = ExNlp.Tokenizer.standard("Hello, world!")

      assert Enum.at(tokens, 0).start_offset == 0
      assert Enum.at(tokens, 0).end_offset == 5
      assert Enum.at(tokens, 1).start_offset == 7
      assert Enum.at(tokens, 1).end_offset == 12
    end
  end

  describe "whitespace tokenizer" do
    test "tokenizes basic text" do
      tokens = ExNlp.Tokenizer.whitespace("Hello world")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
    end

    test "preserves case" do
      tokens = ExNlp.Tokenizer.whitespace("Hello WORLD")

      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "WORLD"
    end

    test "preserves punctuation in tokens" do
      tokens = ExNlp.Tokenizer.whitespace("Hello, world!")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello,"
      assert Enum.at(tokens, 1).text == "world!"
    end

    test "handles multiple spaces" do
      tokens = ExNlp.Tokenizer.whitespace("Hello    world")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
    end

    test "handles empty string" do
      tokens = ExNlp.Tokenizer.whitespace("")
      assert tokens == []
    end

    test "handles whitespace-only string" do
      tokens = ExNlp.Tokenizer.whitespace("   ")
      assert tokens == []
    end

    test "tracks offsets correctly" do
      tokens = ExNlp.Tokenizer.whitespace("Hello world")

      assert Enum.at(tokens, 0).start_offset == 0
      assert Enum.at(tokens, 0).end_offset == 5
      assert Enum.at(tokens, 1).start_offset == 6
      assert Enum.at(tokens, 1).end_offset == 11
    end
  end

  describe "ngram tokenizer" do
    test "generates character n-grams" do
      tokens = ExNlp.Tokenizer.ngram("hello", 2, 2)

      assert length(tokens) == 4
      assert Enum.at(tokens, 0).text == "he"
      assert Enum.at(tokens, 1).text == "el"
      assert Enum.at(tokens, 2).text == "ll"
      assert Enum.at(tokens, 3).text == "lo"
    end

    test "generates multiple n-gram sizes" do
      tokens = ExNlp.Tokenizer.ngram("hello", 2, 3)

      # Should have 2-grams and 3-grams
      assert length(tokens) >= 4

      # Check that we have both 2-grams and 3-grams
      ngram_lengths = Enum.map(tokens, fn t -> String.length(t.text) end)
      assert 2 in ngram_lengths
      assert 3 in ngram_lengths
    end

    test "handles short text" do
      tokens = ExNlp.Tokenizer.ngram("hi", 2, 3)

      # Should generate 1 2-gram since text is too short for 3-grams
      assert length(tokens) == 1
      assert Enum.at(tokens, 0).text == "hi"
      assert Enum.at(tokens, 0).position == 0
    end

    test "handles text shorter than min_gram" do
      tokens = ExNlp.Tokenizer.ngram("h", 2, 3)
      assert tokens == []
    end

    test "handles empty string" do
      tokens = ExNlp.Tokenizer.ngram("", 2, 3)
      assert tokens == []
    end

    test "defaults to min_gram=2, max_gram=3" do
      tokens = ExNlp.Tokenizer.ngram("hello")

      assert length(tokens) > 4
      ngram_lengths = Enum.map(tokens, fn t -> String.length(t.text) end)
      assert 2 in ngram_lengths
      assert 3 in ngram_lengths
    end

    test "tracks positions correctly" do
      tokens = ExNlp.Tokenizer.ngram("abc", 1, 1)

      positions = Enum.map(tokens, fn t -> t.position end)
      assert positions == [0, 1, 2]
    end
  end

  describe "regex tokenizer" do
    test "tokenizes with regex pattern" do
      tokens = ExNlp.Tokenizer.regex("Hello123 world456", ~r/\w+/)

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello123"
      assert Enum.at(tokens, 1).text == "world456"
    end

    test "accepts string pattern" do
      tokens = ExNlp.Tokenizer.regex("abc def ghi", "[a-c]+")

      assert length(tokens) == 1
      assert Enum.at(tokens, 0).text == "abc"
    end

    test "tracks offsets correctly" do
      tokens = ExNlp.Tokenizer.regex("abc def", ~r/\w+/)

      assert Enum.at(tokens, 0).start_offset == 0
      assert Enum.at(tokens, 0).end_offset == 3
      assert Enum.at(tokens, 1).start_offset == 4
      assert Enum.at(tokens, 1).end_offset == 7
    end

    test "handles non-matching pattern" do
      tokens = ExNlp.Tokenizer.regex("abc def", ~r/\d+/)
      assert tokens == []
    end

    test "handles empty string" do
      tokens = ExNlp.Tokenizer.regex("", ~r/\w+/)
      assert tokens == []
    end
  end

  describe "integration with Filter" do
    test "tokens work with Filter.lowercase" do
      tokens = ExNlp.Tokenizer.standard("Hello WORLD")
      filtered = ExNlp.Filter.lowercase(tokens)

      assert Enum.at(filtered, 0).text == "hello"
      assert Enum.at(filtered, 1).text == "world"
    end

    test "tokens work with Filter.stop_words" do
      tokens = ExNlp.Tokenizer.standard("the quick brown")
      filtered = ExNlp.Filter.stop_words(tokens, :english)

      assert length(filtered) == 2
      assert Enum.at(filtered, 0).text == "quick"
      assert Enum.at(filtered, 1).text == "brown"
    end

    test "tokens work with Canonical.canonicalize_tokens" do
      tokens = ExNlp.Tokenizer.standard("running jumping")
      stemmed = ExNlp.Canonical.canonicalize_tokens(tokens, :english)

      assert Enum.at(stemmed, 0).text == "run"
      assert Enum.at(stemmed, 1).text == "jump"

      # Position and offset information preserved
      assert Enum.at(stemmed, 0).position == 0
      assert Enum.at(stemmed, 1).position == 1
    end

    test "tokens work with multiple filters" do
      tokens =
        "The quick brown fox"
        |> ExNlp.Tokenizer.standard()
        |> ExNlp.Filter.stop_words(:english)
        |> ExNlp.Canonical.canonicalize_tokens(:english)

      assert length(tokens) == 3
      assert Enum.at(tokens, 0).text == "quick"
      assert Enum.at(tokens, 1).text == "brown"
      assert Enum.at(tokens, 2).text == "fox"
    end
  end

  describe "edge cases" do
    test "handles unicode characters" do
      tokens = ExNlp.Tokenizer.standard("Hello 世界")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "世界"
    end

    test "handles emoji" do
      tokens = ExNlp.Tokenizer.standard("Hello 😀 world")

      # Emoji may be treated as a separate token or part of another token
      # depending on how it's tokenized - check that we get tokens
      assert length(tokens) >= 2
      assert Enum.at(tokens, 0).text == "Hello"
      # The emoji might be a token or part of another token
    end

    test "handles numbers" do
      tokens = ExNlp.Tokenizer.standard("Hello 123 world")

      assert length(tokens) == 3
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "123"
      assert Enum.at(tokens, 2).text == "world"
    end

    test "handles special characters" do
      tokens = ExNlp.Tokenizer.standard("Hello @#$ world")

      # Special characters may be split out as separate tokens or skipped
      # The exact behavior depends on tokenization rules
      assert length(tokens) >= 2
      assert Enum.at(tokens, 0).text == "Hello"
      # The last token should be "world"
      last_token = List.last(tokens)
      assert last_token.text == "world"
    end
  end
end
