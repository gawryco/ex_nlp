defmodule ExNlp.Ranking.Bm25Test do
  use ExUnit.Case
  doctest ExNlp.Ranking.Bm25

  alias ExNlp.Ranking.Bm25

  describe "score/2" do
    test "scores documents against a query" do
      documents = [
        "BM25 is a ranking function",
        "used by search engines",
        "to rank matching documents"
      ]
      query = ["ranking", "search", "function"]
      scores = Bm25.score(documents, query)

      assert is_list(scores)
      assert length(scores) == 3
      Enum.each(scores, fn score -> assert is_float(score) end)
    end

    test "query as string is tokenized" do
      documents = ["BM25 is a ranking function", "used by search engines"]
      scores = Bm25.score(documents, "ranking search")

      assert is_list(scores)
      assert length(scores) == 2
    end

    test "returns higher scores for more relevant documents" do
      documents = [
        "BM25 is a ranking function",
        "used by search engines",
        "unrelated content here"
      ]
      query = ["ranking", "function"]
      scores = Bm25.score(documents, query)

      # First document should have highest score (contains both words)
      assert Enum.at(scores, 0) > Enum.at(scores, 1)
      # Second document may score 0 if it doesn't contain query terms
      assert Enum.at(scores, 0) > Enum.at(scores, 2)
    end

    test "works with custom k1 and b parameters" do
      documents = ["BM25 is a ranking function", "used by search engines"]
      query = ["ranking", "search"]

      scores_default = Bm25.score(documents, query)
      scores_custom = Bm25.score(documents, query, k1: 1.5, b: 0.8)

      assert length(scores_default) == length(scores_custom)
      # Scores should be different (but both valid)
      assert scores_default != scores_custom
    end

    test "integrates with stemming" do
      documents = ["The fox is jumping", "A fox runs fast"]
      query = ["jump"]

      scores = Bm25.score(documents, query, stem: true, language: :english)

      assert is_list(scores)
      # First document should have higher score (contains "jumping" which stems to "jump")
      assert Enum.at(scores, 0) > Enum.at(scores, 1)
    end

    test "integrates with stopword removal" do
      documents = ["The quick brown fox", "A brown dog"]
      query = ["the", "brown"]

      scores_with = Bm25.score(documents, query)
      scores_without = Bm25.score(documents, query, remove_stopwords: true)

      # Scores should be different
      assert scores_with != scores_without
    end

    test "works with pre-tokenized documents" do
      tokenized_docs = [["bm25", "is", "ranking"], ["search", "engines"]]
      query = ["ranking", "search"]

      scores = Bm25.score(tokenized_docs, query)

      assert is_list(scores)
      assert length(scores) == 2
    end

    test "works with custom tokenizer" do
      tokenizer = fn text -> String.split(text, ",") |> Enum.map(&String.trim/1) end
      documents = ["bm25,ranking,function", "search,engines"]
      query = ["ranking", "search"]

      scores = Bm25.score(documents, query, tokenizer: tokenizer)

      assert is_list(scores)
      assert length(scores) == 2
    end
  end

  describe "score_document/3" do
    test "scores a single document against a corpus" do
      documents = ["BM25 is a ranking function", "used by search engines"]
      query = ["ranking", "search"]
      score = Bm25.score_document("BM25 is a ranking function", query, documents)

      assert is_float(score)
      assert score > 0
    end

    test "returns 0 for completely irrelevant document" do
      documents = ["BM25 is a ranking function", "used by search engines"]
      query = ["unrelated", "words"]
      score = Bm25.score_document("completely different content", query, documents)

      assert score == 0.0
    end

    test "works with options" do
      documents = ["BM25 is a ranking function", "another document"]
      query = ["ranking", "function"]
      score_default = Bm25.score_document("BM25 is a ranking function", query, documents)
      score_custom = Bm25.score_document("BM25 is a ranking function", query, documents,
        k1: 1.5,
        b: 0.8
      )

      assert is_float(score_default)
      assert is_float(score_custom)
      assert score_default != score_custom
    end

    test "handles empty query" do
      documents = ["BM25 is a ranking function"]
      score = Bm25.score_document("BM25 is a ranking function", [], documents)

      assert score == 0.0
    end

    test "handles empty corpus" do
      score = Bm25.score_document("BM25 is a ranking function", ["ranking"], [])

      assert is_float(score)
      assert score >= 0
    end
  end

  describe "parameter validation" do
    test "uses default k1 and b when not specified" do
      documents = ["test document",]
      query = ["test"]
      scores = Bm25.score(documents, query)

      assert is_list(scores)
      assert length(scores) == 1
    end

    test "accepts custom k1 and b values" do
      documents = ["test document", "another document", "case"]
      query = ["test"]

      # Different k1 values should produce different scores
      scores1 = Bm25.score(documents, query, k1: 1.0)
      scores2 = Bm25.score(documents, query, k1: 2.2)

      assert scores1 != scores2
    end
  end

  describe "integration scenarios" do
    test "real-world search scenario" do
      documents = [
        "Python is a programming language",
        "Java is also a programming language",
        "The weather today is nice"
      ]
      query = ["programming", "language"]

      scores = Bm25.score(documents, query)

      # First two documents should have higher scores than the third
      assert Enum.at(scores, 0) > Enum.at(scores, 2)
      assert Enum.at(scores, 1) > Enum.at(scores, 2)
    end

    test "handles duplicate query terms" do
      documents = ["test test test", "other content"]
      query = ["test", "test"]  # Duplicate terms

      scores = Bm25.score(documents, query)

      # First document should have higher score due to term frequency
      assert Enum.at(scores, 0) > Enum.at(scores, 1)
    end
  end
end
