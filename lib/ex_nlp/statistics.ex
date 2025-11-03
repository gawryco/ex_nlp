defmodule ExNlp.Statistics do
  @moduledoc """
  Corpus-level term statistics.

  This module provides functions for calculating various statistics about
  terms in documents and corpora, useful for search engine analysis.

  ## Examples

      # Term frequency in a document
      iex> ExNlp.Statistics.term_frequency("cat", ["the", "cat", "sat", "on", "the", "mat"])
      1

      # Document frequency in a corpus
      iex> corpus = [["cat", "dog"], ["cat", "bird"], ["dog", "fish"]]
      iex> ExNlp.Statistics.document_frequency("cat", corpus)
      2

      # Most frequent terms
      iex> corpus = [["cat", "dog"], ["cat", "cat"], ["dog"]]
      iex> ExNlp.Statistics.most_frequent(corpus, 2)
      [{"cat", 3}, {"dog", 2}]
  """

  @typedoc "A token can be a string"
  @type token :: String.t()

  @typedoc "A document is a list of tokens"
  @type document :: [token()]

  @typedoc "A corpus is a list of documents"
  @type corpus :: [document()]

  @doc """
  Counts the number of occurrences of a term in a document.

  ## Examples

      iex> ExNlp.Statistics.term_frequency("cat", ["the", "cat", "sat", "on", "the", "mat"])
      1

      iex> ExNlp.Statistics.term_frequency("the", ["the", "cat", "sat", "on", "the", "mat"])
      2
  """
  @spec term_frequency(String.t(), document()) :: non_neg_integer()
  def term_frequency(term, document) when is_list(document) do
    Enum.count(document, &(&1 == term))
  end

  @doc """
  Counts the number of documents containing a term in a corpus.

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat", "bird"], ["dog", "fish"]]
      iex> ExNlp.Statistics.document_frequency("cat", corpus)
      2

      iex> corpus = [["cat", "dog"], ["cat", "bird"], ["dog", "fish"]]
      iex> ExNlp.Statistics.document_frequency("bird", corpus)
      1
  """
  @spec document_frequency(String.t(), corpus()) :: non_neg_integer()
  def document_frequency(term, corpus) when is_list(corpus) do
    Enum.count(corpus, fn doc -> term in doc end)
  end

  @doc """
  Counts the total number of occurrences of a term across all documents in a corpus.

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat", "cat"], ["dog"]]
      iex> ExNlp.Statistics.collection_frequency("cat", corpus)
      3
  """
  @spec collection_frequency(String.t(), corpus()) :: non_neg_integer()
  def collection_frequency(term, corpus) when is_list(corpus) do
    Enum.reduce(corpus, 0, fn doc, acc -> acc + term_frequency(term, doc) end)
  end

  @doc """
  Returns the number of unique terms in a corpus.

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat", "bird"], ["dog"]]
      iex> ExNlp.Statistics.vocabulary_size(corpus)
      3
  """
  @spec vocabulary_size(corpus()) :: non_neg_integer()
  def vocabulary_size(corpus) when is_list(corpus) do
    corpus
    |> List.flatten()
    |> Enum.uniq()
    |> length()
  end

  @doc """
  Calculates the average document length (number of tokens) in a corpus.

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat"], ["dog", "fish", "bird"]]
      iex> ExNlp.Statistics.average_document_length(corpus)
      2.0
  """
  @spec average_document_length(corpus()) :: float()
  def average_document_length(corpus) when is_list(corpus) do
    if Enum.empty?(corpus) do
      0.0
    else
      total_length = Enum.reduce(corpus, 0, fn doc, acc -> acc + length(doc) end)
      total_length / length(corpus)
    end
  end

  @doc """
  Returns the top N most frequent terms in a corpus.

  Returns a list of `{term, count}` tuples sorted by frequency (descending).

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat", "cat"], ["dog"]]
      iex> ExNlp.Statistics.most_frequent(corpus, 2)
      [{"cat", 3}, {"dog", 2}]
  """
  @spec most_frequent(corpus(), non_neg_integer()) :: [{String.t(), non_neg_integer()}]
  def most_frequent(corpus, n) when is_list(corpus) and is_integer(n) and n > 0 do
    corpus
    |> List.flatten()
    |> Enum.frequencies()
    |> Enum.sort_by(fn {_term, count} -> count end, :desc)
    |> Enum.take(n)
  end

  @doc """
  Returns comprehensive statistics for a term in a corpus.

  Returns a map with:
  - `:term_frequency` - Average TF across documents containing the term
  - `:document_frequency` - Number of documents containing the term
  - `:collection_frequency` - Total occurrences in corpus
  - `:documents` - List of document indices containing the term

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat", "cat"], ["dog"]]
      iex> stats = ExNlp.Statistics.term_statistics("cat", corpus)
      iex> stats[:document_frequency]
      2
      iex> stats[:collection_frequency]
      3
  """
  @spec term_statistics(String.t(), corpus()) :: %{
    term_frequency: float(),
    document_frequency: non_neg_integer(),
    collection_frequency: non_neg_integer(),
    documents: [non_neg_integer()]
  }
  def term_statistics(term, corpus) when is_list(corpus) do
    df = document_frequency(term, corpus)
    cf = collection_frequency(term, corpus)

    # Calculate average TF in documents that contain the term
    documents_with_term =
      corpus
      |> Enum.with_index()
      |> Enum.filter(fn {doc, _idx} -> term in doc end)

    avg_tf =
      if df > 0 do
        total_tf =
          Enum.reduce(documents_with_term, 0, fn {doc, _idx}, acc ->
            acc + term_frequency(term, doc)
          end)

        total_tf / df
      else
        0.0
      end

    document_indices = Enum.map(documents_with_term, fn {_doc, idx} -> idx end)

    %{
      term_frequency: avg_tf,
      document_frequency: df,
      collection_frequency: cf,
      documents: document_indices
    }
  end
end
