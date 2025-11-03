defmodule ExNlp.Ranking.TfIdfTest do
  use ExUnit.Case
  doctest ExNlp.Ranking.TfIdf

  alias ExNlp.Ranking.TfIdf

  describe "calculate/3" do
    test "calculates TF-IDF for a word in a document" do
      documents = ["dog hat", "dog", "cat mat", "duck"]
      result = TfIdf.calculate("dog", "nice dog dog", documents)

      assert is_float(result)
      assert result > 0
    end

    test "returns 0 for word not in document" do
      documents = ["dog hat", "dog", "cat mat"]
      result = TfIdf.calculate("cat", "nice dog", documents)

      assert result == 0.0
    end

    test "works with pre-tokenized documents" do
      tokenized_doc = ["nice", "dog", "dog"]
      tokenized_corpus = [["dog", "hat"], ["dog"], ["cat", "mat"], ["duck"]]

      result = TfIdf.calculate("dog", tokenized_doc, tokenized_corpus)
      assert is_float(result)
      assert result > 0
    end

    test "integrates with stemming" do
      documents = ["The fox is jumping", "A fox runs fast"]
      result = TfIdf.calculate("jump", "The fox is jumping", documents, stem: true, language: :english)

      assert is_float(result)
      assert result > 0
    end

    test "integrates with stopword removal" do
      documents = ["The quick brown fox", "A brown dog is running"]
      result_with_stopwords = TfIdf.calculate("quick", "The quick brown fox", documents)
      result_without_stopwords = TfIdf.calculate("quick", "The quick brown fox", documents,
        remove_stopwords: true
      )

      # Should have different scores
      assert result_with_stopwords != result_without_stopwords
    end

    test "works with custom tokenizer" do
      tokenizer = fn text -> String.split(text, ",") |> Enum.map(&String.trim/1) end
      documents = ["dog,hat", "cat,mat", "bird,fly"]
      result = TfIdf.calculate("dog", "nice,dog,dog", documents, tokenizer: tokenizer)

      assert is_float(result)
      assert result > 0
    end
  end

  describe "calculate_all/2" do
    test "calculates TF-IDF for all words in a document" do
      documents = ["dog hat", "dog", "cat mat", "duck"]
      results = TfIdf.calculate_all("nice dog", documents)

      assert is_list(results)
      assert length(results) > 0

      # Should be sorted by score (descending)
      scores = Enum.map(results, fn {_word, score} -> score end)
      assert scores == Enum.sort(scores, :desc)
    end

    test "returns tuples with word and score" do
      documents = ["dog hat", "dog"]
      results = TfIdf.calculate_all("nice dog", documents)

      assert is_list(results)
      Enum.each(results, fn item ->
        assert is_tuple(item)
        {word, score} = item
        assert is_binary(word)
        assert is_float(score)
      end)
    end
  end

  describe "term_frequency/2" do
    test "calculates term frequency correctly" do
      doc = ["nice", "dog", "dog"]
      tf = TfIdf.term_frequency("dog", doc)

      assert tf == 2 / 3
    end

    test "returns 0 for word not in document" do
      doc = ["nice", "dog", "dog"]
      tf = TfIdf.term_frequency("cat", doc)

      assert tf == 0.0
    end

    test "handles empty document" do
      tf = TfIdf.term_frequency("dog", [])
      assert tf == 0.0
    end
  end

  describe "inverse_document_frequency/2" do
    test "calculates IDF correctly" do
      corpus = [["dog", "hat"], ["dog"], ["cat", "mat"], ["duck"]]
      idf = TfIdf.inverse_document_frequency("dog", corpus)

      assert is_float(idf)
      assert idf > 0
    end

    test "higher IDF for rare words" do
      corpus = [["dog", "hat"], ["dog"], ["cat", "mat"]]
      idf_common = TfIdf.inverse_document_frequency("dog", corpus)
      idf_rare = TfIdf.inverse_document_frequency("unique", corpus)

      assert idf_rare > idf_common
    end

    test "handles empty corpus" do
      idf = TfIdf.inverse_document_frequency("dog", [])
      assert idf == 0.0
    end
  end

  describe "integration with tokenizers" do
    test "uses standard tokenizer by default" do
      documents = ["The quick brown fox", "A brown dog"]
      result = TfIdf.calculate("brown", "The quick brown fox", documents)

      assert is_float(result)
      assert result >= 0
    end

    test "works with different text formats" do
      documents = ["The quick brown fox", "A brown dog"]

      # String document
      result1 = TfIdf.calculate("brown", "The quick brown fox", documents)

      # Pre-tokenized document
      result2 = TfIdf.calculate("brown", ["the", "quick", "brown", "fox"], documents)

      # Should give same result
      assert abs(result1 - result2) < 0.0001
    end
  end
end
