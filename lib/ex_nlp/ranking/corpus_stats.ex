defmodule ExNlp.Ranking.CorpusStats do
  @moduledoc """
  Pre-computed corpus statistics for efficient search engine indexing.

  This module helps track and manage corpus-level statistics that are essential
  for ranking algorithms like BM25 and TF-IDF. These statistics can be
  incrementally updated as documents are added to the index.

  ## Examples

      iex> docs = %{1 => ["the", "cat"], 2 => ["the", "dog", "runs"]}
      iex> stats = ExNlp.Ranking.CorpusStats.from_documents(docs)
      iex> stats.total_docs
      2
      iex> stats.avg_doc_length
      2.5
  """

  defstruct [
    :total_docs,        # integer() - Total number of documents
    :avg_doc_length,    # float() - Average document length in tokens
    :doc_lengths,       # Map.t(doc_id, integer()) - Length of each document
    :vocabulary_size,   # integer() - Number of unique terms
    :total_tokens       # integer() - Total tokens across all documents
  ]

  @type doc_id :: term()

  @type t :: %__MODULE__{
    total_docs: non_neg_integer(),
    avg_doc_length: float(),
    doc_lengths: %{doc_id() => non_neg_integer()},
    vocabulary_size: non_neg_integer(),
    total_tokens: non_neg_integer()
  }

  @doc """
  Create corpus statistics from a map of documents.

  ## Arguments

  - `documents` - Map of `doc_id => [tokens]`

  ## Examples

      iex> docs = %{1 => ["search", "engine"], 2 => ["information", "retrieval", "system"]}
      iex> stats = ExNlp.Ranking.CorpusStats.from_documents(docs)
      iex> stats.total_docs
      2
      iex> stats.vocabulary_size
      5
      iex> stats.avg_doc_length
      2.5
  """
  @spec from_documents(%{doc_id() => [String.t()]}) :: t()
  def from_documents(documents) when is_map(documents) do
    doc_lengths =
      documents
      |> Enum.map(fn {doc_id, tokens} -> {doc_id, length(tokens)} end)
      |> Map.new()

    total_tokens = Enum.sum(Map.values(doc_lengths))
    total_docs = map_size(documents)

    vocabulary =
      documents
      |> Map.values()
      |> List.flatten()
      |> Enum.uniq()
      |> length()

    %__MODULE__{
      total_docs: total_docs,
      avg_doc_length: if(total_docs > 0, do: total_tokens / total_docs, else: 0.0),
      doc_lengths: doc_lengths,
      vocabulary_size: vocabulary,
      total_tokens: total_tokens
    }
  end

  @doc """
  Create empty corpus statistics.

  ## Examples

      iex> stats = ExNlp.Ranking.CorpusStats.new()
      iex> stats.total_docs
      0
      iex> stats.avg_doc_length
      0.0
  """
  @spec new() :: t()
  def new do
    %__MODULE__{
      total_docs: 0,
      avg_doc_length: 0.0,
      doc_lengths: %{},
      vocabulary_size: 0,
      total_tokens: 0
    }
  end

  @doc """
  Update statistics when adding a new document.

  This provides an efficient way to incrementally update corpus statistics
  without recalculating from scratch.

  ## Arguments

  - `stats` - Current corpus statistics
  - `doc_id` - ID of the new document
  - `tokens` - List of tokens in the new document

  ## Examples

      iex> stats = ExNlp.Ranking.CorpusStats.new()
      iex> stats = ExNlp.Ranking.CorpusStats.add_document(stats, 1, ["search", "engine"])
      iex> stats.total_docs
      1

      iex> stats = ExNlp.Ranking.CorpusStats.new()
      iex> stats = ExNlp.Ranking.CorpusStats.add_document(stats, 1, ["search", "engine"])
      iex> stats.avg_doc_length
      2.0
      iex> stats = ExNlp.Ranking.CorpusStats.add_document(stats, 2, ["information"])
      iex> stats.total_docs
      2
      iex> stats.avg_doc_length
      1.5
  """
  @spec add_document(t(), doc_id(), [String.t()]) :: t()
  def add_document(%__MODULE__{} = stats, doc_id, tokens) when is_list(tokens) do
    doc_length = length(tokens)
    new_total_docs = stats.total_docs + 1
    new_total_tokens = stats.total_tokens + doc_length

    # Note: vocabulary_size is not updated here as it would require
    # tracking all unique terms, which is expensive. Use refresh_vocabulary/2
    # if you need accurate vocabulary tracking.

    %{stats |
      total_docs: new_total_docs,
      total_tokens: new_total_tokens,
      avg_doc_length: new_total_tokens / new_total_docs,
      doc_lengths: Map.put(stats.doc_lengths, doc_id, doc_length)
    }
  end

  @doc """
  Remove a document from statistics.

  ## Arguments

  - `stats` - Current corpus statistics
  - `doc_id` - ID of the document to remove

  ## Examples

      iex> docs = %{1 => ["search", "engine"], 2 => ["information"]}
      iex> stats = ExNlp.Ranking.CorpusStats.from_documents(docs)
      iex> stats = ExNlp.Ranking.CorpusStats.remove_document(stats, 2)
      iex> stats.total_docs
      1
      iex> stats.avg_doc_length
      2.0
  """
  @spec remove_document(t(), doc_id()) :: t()
  def remove_document(%__MODULE__{} = stats, doc_id) do
    case Map.get(stats.doc_lengths, doc_id) do
      nil ->
        stats

      doc_length ->
        new_doc_lengths = Map.delete(stats.doc_lengths, doc_id)
        new_total_docs = stats.total_docs - 1
        new_total_tokens = stats.total_tokens - doc_length

        new_avg_doc_length =
          if new_total_docs > 0,
            do: new_total_tokens / new_total_docs,
            else: 0.0

        %{stats |
          total_docs: new_total_docs,
          total_tokens: new_total_tokens,
          avg_doc_length: new_avg_doc_length,
          doc_lengths: new_doc_lengths
        }
    end
  end

  @doc """
  Refresh vocabulary size by counting unique terms.

  This is an expensive operation that should be done periodically,
  not on every document addition.

  ## Arguments

  - `stats` - Current corpus statistics
  - `documents` - Map of `doc_id => [tokens]`

  ## Examples

      iex> docs = %{1 => ["search", "engine"], 2 => ["search", "algorithm"]}
      iex> stats = ExNlp.Ranking.CorpusStats.from_documents(docs)
      iex> stats.vocabulary_size
      3
  """
  @spec refresh_vocabulary(t(), %{doc_id() => [String.t()]}) :: t()
  def refresh_vocabulary(%__MODULE__{} = stats, documents) when is_map(documents) do
    vocabulary_size =
      documents
      |> Map.values()
      |> List.flatten()
      |> Enum.uniq()
      |> length()

    %{stats | vocabulary_size: vocabulary_size}
  end

  @doc """
  Check if corpus statistics are stale based on document additions.

  Returns `true` if the number of documents added since the last
  refresh exceeds the threshold.

  ## Arguments

  - `original_total` - Total documents when statistics were last calculated
  - `current_total` - Current total documents
  - `threshold` - Fraction of growth that constitutes staleness (default: 0.05 = 5%)

  ## Examples

      iex> ExNlp.Ranking.CorpusStats.stale?(100, 105, 0.05)
      false

      iex> ExNlp.Ranking.CorpusStats.stale?(100, 110, 0.05)
      true
  """
  @spec stale?(non_neg_integer(), non_neg_integer(), float()) :: boolean()
  def stale?(original_total, current_total, threshold \\ 0.05)
      when is_number(original_total) and is_number(current_total) and is_float(threshold) do
    if original_total == 0 do
      current_total > 0
    else
      (current_total - original_total) / original_total > threshold
    end
  end
end
