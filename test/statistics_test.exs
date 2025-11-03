defmodule ExNlp.StatisticsTest do
  use ExUnit.Case
  doctest ExNlp.Statistics

  alias ExNlp.Statistics

  describe "term_frequency/2" do
    test "counts term occurrences in a document" do
      doc = ["the", "quick", "brown", "fox", "the"]
      assert Statistics.term_frequency("the", doc) == 2
      assert Statistics.term_frequency("fox", doc) == 1
      assert Statistics.term_frequency("dog", doc) == 0
    end

    test "handles empty document" do
      assert Statistics.term_frequency("word", []) == 0
    end
  end

  describe "document_frequency/2" do
    test "counts documents containing a term" do
      corpus = [["cat", "dog"], ["cat", "bird"], ["dog", "fish"]]
      assert Statistics.document_frequency("cat", corpus) == 2
      assert Statistics.document_frequency("dog", corpus) == 2
      assert Statistics.document_frequency("bird", corpus) == 1
      assert Statistics.document_frequency("nonexistent", corpus) == 0
    end

    test "handles empty corpus" do
      assert Statistics.document_frequency("word", []) == 0
    end
  end

  describe "collection_frequency/2" do
    test "counts total occurrences across corpus" do
      corpus = [["cat", "dog"], ["cat", "cat"], ["dog"]]
      assert Statistics.collection_frequency("cat", corpus) == 3
      assert Statistics.collection_frequency("dog", corpus) == 2
    end
  end

  describe "vocabulary_size/1" do
    test "counts unique terms in corpus" do
      corpus = [["cat", "dog"], ["cat", "bird"], ["dog"]]
      assert Statistics.vocabulary_size(corpus) == 3
    end

    test "handles empty corpus" do
      assert Statistics.vocabulary_size([]) == 0
    end

    test "handles duplicate terms" do
      corpus = [["cat", "cat", "cat"], ["cat", "dog"]]
      assert Statistics.vocabulary_size(corpus) == 2
    end
  end

  describe "average_document_length/1" do
    test "calculates average length" do
      corpus = [["cat", "dog"], ["cat"], ["dog", "fish", "bird"]]
      assert Statistics.average_document_length(corpus) == 2.0
    end

    test "handles empty corpus" do
      assert Statistics.average_document_length([]) == 0.0
    end
  end

  describe "most_frequent/2" do
    test "returns top N terms sorted by frequency" do
      corpus = [["cat", "dog"], ["cat", "cat"], ["dog"]]
      result = Statistics.most_frequent(corpus, 2)
      assert result == [{"cat", 3}, {"dog", 2}]
    end

    test "handles N larger than vocabulary" do
      corpus = [["cat", "dog"]]
      result = Statistics.most_frequent(corpus, 10)
      assert length(result) == 2
    end
  end

  describe "term_statistics/2" do
    test "returns comprehensive term statistics" do
      corpus = [["cat", "dog"], ["cat", "cat"], ["dog"]]
      stats = Statistics.term_statistics("cat", corpus)

      assert stats[:document_frequency] == 2
      assert stats[:collection_frequency] == 3
      assert stats[:term_frequency] == 1.5
      assert stats[:documents] == [0, 1]
    end

    test "handles term not in corpus" do
      corpus = [["cat", "dog"]]
      stats = Statistics.term_statistics("nonexistent", corpus)

      assert stats[:document_frequency] == 0
      assert stats[:collection_frequency] == 0
      assert stats[:term_frequency] == 0.0
      assert stats[:documents] == []
    end
  end
end
