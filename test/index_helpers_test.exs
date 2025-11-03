defmodule ExNlp.Ranking.IndexHelpersTest do
  use ExUnit.Case
  doctest ExNlp.Ranking.IndexHelpers

  alias ExNlp.Ranking.{IndexHelpers, CorpusStats}

  describe "build_term_stats/2" do
    test "builds term statistics with IDF and postings" do
      documents = %{
        1 => ["search", "engine"],
        2 => ["search", "algorithm"],
        3 => ["engine"]
      }

      stats = IndexHelpers.build_term_stats(documents)

      assert Map.has_key?(stats, "search")
      assert Map.has_key?(stats, "engine")
      assert Map.has_key?(stats, "algorithm")

      # Check search term
      search_stats = stats["search"]
      assert search_stats.doc_frequency == 2
      assert length(search_stats.postings) == 2
      assert is_float(search_stats.idf)
      assert search_stats.idf > 0

      # Check engine term
      engine_stats = stats["engine"]
      assert engine_stats.doc_frequency == 2
    end

    test "calculates correct term frequencies in postings" do
      documents = %{
        1 => ["search", "search", "engine"],
        2 => ["search"]
      }

      stats = IndexHelpers.build_term_stats(documents)
      search_postings = stats["search"].postings

      # Should have postings for both documents
      assert length(search_postings) == 2

      # Check term frequencies
      postings_map = Map.new(search_postings)
      assert postings_map[1] == 2  # "search" appears twice in doc 1
      assert postings_map[2] == 1  # "search" appears once in doc 2
    end

    test "handles empty documents" do
      stats = IndexHelpers.build_term_stats(%{})

      assert stats == %{}
    end
  end

  describe "document_term_stats/1" do
    test "returns term frequencies for a document" do
      tokens = ["search", "engine", "search"]

      term_stats = IndexHelpers.document_term_stats(tokens)

      assert term_stats["search"] == 2
      assert term_stats["engine"] == 1
    end

    test "handles empty token list" do
      term_stats = IndexHelpers.document_term_stats([])

      assert term_stats == %{}
    end

    test "handles single unique token" do
      tokens = ["search"]

      term_stats = IndexHelpers.document_term_stats(tokens)

      assert term_stats["search"] == 1
    end
  end

  describe "score_term_postings/4" do
    test "scores documents containing a term" do
      postings = [{1, 2}, {2, 1}]
      documents = %{
        1 => ["search", "search", "engine"],
        2 => ["search"]
      }
      corpus_stats = CorpusStats.from_documents(documents)
      idf = 0.5

      scores = IndexHelpers.score_term_postings(postings, idf, corpus_stats)

      assert length(scores) == 2

      # Verify structure
      Enum.each(scores, fn {doc_id, score} ->
        assert doc_id in [1, 2]
        assert is_float(score)
        assert score > 0
      end)
    end

    test "handles empty postings" do
      corpus_stats = CorpusStats.new()

      scores = IndexHelpers.score_term_postings([], 1.0, corpus_stats)

      assert scores == []
    end
  end

  describe "extract_vocabulary/1" do
    test "extracts unique terms from documents" do
      documents = %{
        1 => ["search", "engine"],
        2 => ["search", "algorithm"],
        3 => ["engine"]
      }

      vocab = IndexHelpers.extract_vocabulary(documents)

      assert length(vocab) == 3
      assert "search" in vocab
      assert "engine" in vocab
      assert "algorithm" in vocab
    end

    test "handles documents with duplicate terms" do
      documents = %{
        1 => ["search", "search", "engine"],
        2 => ["search"]
      }

      vocab = IndexHelpers.extract_vocabulary(documents)

      assert length(vocab) == 2
      assert "search" in vocab
      assert "engine" in vocab
    end

    test "handles empty documents" do
      vocab = IndexHelpers.extract_vocabulary(%{})

      assert vocab == []
    end
  end

  describe "document_frequencies/1" do
    test "calculates document frequency for each term" do
      documents = %{
        1 => ["search", "engine"],
        2 => ["search", "algorithm"],
        3 => ["engine"]
      }

      df = IndexHelpers.document_frequencies(documents)

      assert df["search"] == 2
      assert df["engine"] == 2
      assert df["algorithm"] == 1
    end

    test "counts each document only once per term" do
      documents = %{
        1 => ["search", "search", "search"],
        2 => ["search"]
      }

      df = IndexHelpers.document_frequencies(documents)

      # Even though "search" appears 3 times in doc 1, it should only count as 1
      assert df["search"] == 2
    end

    test "handles empty documents" do
      df = IndexHelpers.document_frequencies(%{})

      assert df == %{}
    end
  end

  describe "merge_term_stats/2" do
    test "merges term statistics from multiple sources" do
      stats1 = %{
        "search" => %{
          doc_frequency: 1,
          postings: [{1, 2}],
          idf: 0.5
        }
      }

      stats2 = %{
        "search" => %{
          doc_frequency: 1,
          postings: [{2, 1}],
          idf: 0.5
        }
      }

      documents = %{
        1 => ["search", "search"],
        2 => ["search"]
      }
      corpus_stats = CorpusStats.from_documents(documents)

      merged = IndexHelpers.merge_term_stats([stats1, stats2], corpus_stats)

      assert merged["search"].doc_frequency == 2
      assert length(merged["search"].postings) == 2
      assert is_float(merged["search"].idf)
    end

    test "handles non-overlapping terms" do
      stats1 = %{"search" => %{doc_frequency: 1, postings: [{1, 1}], idf: 0.5}}
      stats2 = %{"engine" => %{doc_frequency: 1, postings: [{2, 1}], idf: 0.5}}

      documents = %{
        1 => ["search"],
        2 => ["engine"]
      }
      corpus_stats = CorpusStats.from_documents(documents)

      merged = IndexHelpers.merge_term_stats([stats1, stats2], corpus_stats)

      assert Map.has_key?(merged, "search")
      assert Map.has_key?(merged, "engine")
    end

    test "handles empty term stats list" do
      corpus_stats = CorpusStats.new()

      merged = IndexHelpers.merge_term_stats([], corpus_stats)

      assert merged == %{}
    end
  end
end
