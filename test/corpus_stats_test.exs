defmodule ExNlp.Ranking.CorpusStatsTest do
  use ExUnit.Case
  doctest ExNlp.Ranking.CorpusStats

  alias ExNlp.Ranking.CorpusStats

  describe "from_documents/1" do
    test "calculates statistics from document map" do
      documents = %{
        1 => ["search", "engine"],
        2 => ["information", "retrieval", "system"]
      }

      stats = CorpusStats.from_documents(documents)

      assert stats.total_docs == 2
      assert stats.total_tokens == 5
      assert stats.avg_doc_length == 2.5
      assert stats.vocabulary_size == 5
      assert stats.doc_lengths[1] == 2
      assert stats.doc_lengths[2] == 3
    end

    test "handles empty documents" do
      stats = CorpusStats.from_documents(%{})

      assert stats.total_docs == 0
      assert stats.total_tokens == 0
      assert stats.avg_doc_length == 0.0
      assert stats.vocabulary_size == 0
    end

    test "handles duplicate terms correctly" do
      documents = %{
        1 => ["search", "search", "engine"],
        2 => ["search", "algorithm"]
      }

      stats = CorpusStats.from_documents(documents)

      assert stats.total_docs == 2
      assert stats.total_tokens == 5
      assert stats.vocabulary_size == 3  # search, engine, algorithm
    end
  end

  describe "new/0" do
    test "creates empty statistics" do
      stats = CorpusStats.new()

      assert stats.total_docs == 0
      assert stats.avg_doc_length == 0.0
      assert stats.doc_lengths == %{}
      assert stats.vocabulary_size == 0
      assert stats.total_tokens == 0
    end
  end

  describe "add_document/3" do
    test "updates statistics when adding a document" do
      stats = CorpusStats.new()

      stats = CorpusStats.add_document(stats, 1, ["search", "engine"])

      assert stats.total_docs == 1
      assert stats.total_tokens == 2
      assert stats.avg_doc_length == 2.0
      assert stats.doc_lengths[1] == 2
    end

    test "correctly recalculates average on multiple additions" do
      stats = CorpusStats.new()

      stats = CorpusStats.add_document(stats, 1, ["search", "engine"])
      assert stats.avg_doc_length == 2.0

      stats = CorpusStats.add_document(stats, 2, ["information"])
      assert stats.avg_doc_length == 1.5

      stats = CorpusStats.add_document(stats, 3, ["algorithm", "ranking", "system"])
      assert stats.avg_doc_length == 2.0
    end

    test "handles empty token list" do
      stats = CorpusStats.new()
      stats = CorpusStats.add_document(stats, 1, [])

      assert stats.total_docs == 1
      assert stats.total_tokens == 0
      assert stats.avg_doc_length == 0.0
    end
  end

  describe "remove_document/2" do
    test "removes a document and updates statistics" do
      documents = %{
        1 => ["search", "engine"],
        2 => ["information"]
      }

      stats = CorpusStats.from_documents(documents)
      stats = CorpusStats.remove_document(stats, 2)

      assert stats.total_docs == 1
      assert stats.total_tokens == 2
      assert stats.avg_doc_length == 2.0
      assert Map.has_key?(stats.doc_lengths, 1)
      refute Map.has_key?(stats.doc_lengths, 2)
    end

    test "handles removing non-existent document" do
      documents = %{1 => ["search", "engine"]}
      stats = CorpusStats.from_documents(documents)

      stats_after = CorpusStats.remove_document(stats, 999)

      assert stats_after == stats
    end

    test "handles removing last document" do
      documents = %{1 => ["search"]}
      stats = CorpusStats.from_documents(documents)
      stats = CorpusStats.remove_document(stats, 1)

      assert stats.total_docs == 0
      assert stats.total_tokens == 0
      assert stats.avg_doc_length == 0.0
      assert stats.doc_lengths == %{}
    end
  end

  describe "refresh_vocabulary/2" do
    test "recalculates vocabulary size" do
      documents = %{
        1 => ["search", "engine"],
        2 => ["search", "algorithm"]
      }

      stats = CorpusStats.new()
      stats = CorpusStats.refresh_vocabulary(stats, documents)

      assert stats.vocabulary_size == 3
    end

    test "handles empty documents" do
      stats = CorpusStats.new()
      stats = CorpusStats.refresh_vocabulary(stats, %{})

      assert stats.vocabulary_size == 0
    end
  end

  describe "stale?/3" do
    test "returns false when growth is below threshold" do
      refute CorpusStats.stale?(100, 104, 0.05)
    end

    test "returns true when growth exceeds threshold" do
      assert CorpusStats.stale?(100, 110, 0.05)
    end

    test "returns true when original is zero and current is non-zero" do
      assert CorpusStats.stale?(0, 10, 0.05)
    end

    test "returns false when both are zero" do
      refute CorpusStats.stale?(0, 0, 0.05)
    end

    test "works with custom threshold" do
      refute CorpusStats.stale?(100, 105, 0.10)
      assert CorpusStats.stale?(100, 115, 0.10)
    end
  end
end
