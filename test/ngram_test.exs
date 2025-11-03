defmodule ExNlp.NgramTest do
  use ExUnit.Case
  doctest ExNlp.Ngram

  alias ExNlp.Ngram

  describe "word_ngrams/3" do
    test "generates n-grams for specified range" do
      tokens = ["the", "quick", "brown", "fox"]
      result = Ngram.word_ngrams(tokens, 2, 3)

      assert "the quick" in result
      assert "quick brown" in result
      assert "brown fox" in result
      assert "the quick brown" in result
      assert "quick brown fox" in result
      assert length(result) == 5
    end

    test "handles single n value" do
      tokens = ["the", "quick", "brown"]
      result = Ngram.word_ngrams(tokens, 2, 2)
      assert result == ["the quick", "quick brown"]
    end

    test "handles tokens shorter than min_gram" do
      tokens = ["the"]
      assert Ngram.word_ngrams(tokens, 2, 3) == []
    end

    test "handles empty token list" do
      assert Ngram.word_ngrams([], 2, 3) == []
    end
  end

  describe "word_ngrams_with_position/3" do
    test "generates n-grams with position tracking" do
      tokens = ["the", "quick", "brown"]
      result = Ngram.word_ngrams_with_position(tokens, 2, 2)

      assert {0, "the quick"} in result
      assert {1, "quick brown"} in result
    end

    test "positions are 0-indexed" do
      tokens = ["a", "b", "c"]
      result = Ngram.word_ngrams_with_position(tokens, 2, 2)
      assert Enum.at(result, 0) == {0, "a b"}
      assert Enum.at(result, 1) == {1, "b c"}
    end
  end

  describe "bigrams/1" do
    test "generates bigrams" do
      tokens = ["the", "quick", "brown"]
      assert Ngram.bigrams(tokens) == ["the quick", "quick brown"]
    end

    test "handles single token" do
      assert Ngram.bigrams(["single"]) == []
    end
  end

  describe "trigrams/1" do
    test "generates trigrams" do
      tokens = ["the", "quick", "brown", "fox"]
      assert Ngram.trigrams(tokens) == ["the quick brown", "quick brown fox"]
    end

    test "handles insufficient tokens" do
      assert Ngram.trigrams(["a", "b"]) == []
    end
  end

  describe "fourgrams/1" do
    test "generates fourgrams" do
      tokens = ["the", "quick", "brown", "fox", "jumps"]
      result = Ngram.fourgrams(tokens)

      assert "the quick brown fox" in result
      assert "quick brown fox jumps" in result
    end
  end
end
