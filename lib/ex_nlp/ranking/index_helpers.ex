defmodule ExNlp.Ranking.IndexHelpers do
  @moduledoc """
  Helper functions for building search engine indices.

  This module provides utilities for constructing inverted indices and
  managing term statistics, which are essential for efficient search
  engine implementations.

  ## Examples

      # Build term statistics for inverted index
      iex> documents = %{1 => ["search", "engine"], 2 => ["search", "algorithm"]}
      iex> term_stats = ExNlp.Ranking.IndexHelpers.build_term_stats(documents)
      iex> Map.has_key?(term_stats, "search")
      true
      iex> term_stats["search"].doc_frequency
      2
  """

  alias ExNlp.Ranking.{Bm25, TfIdf, CorpusStats}

  @typedoc """
  Term statistics structure containing IDF, document frequency, and postings list.
  """
  @type term_stats :: %{
    idf: float(),
    doc_frequency: non_neg_integer(),
    postings: [{term(), non_neg_integer()}]
  }

  @doc """
  Build term statistics for an inverted index.

  Returns a map suitable for inverted index construction. Each term maps to
  statistics including IDF, document frequency, and postings list with term frequencies.

  ## Arguments

  - `documents` - Map of `doc_id => [tokens]`
  - `opts` - Options passed to IDF calculation (see `TfIdf.inverse_document_frequency/4`)

  ## Returns

  Map of `term => %{idf: float(), doc_frequency: integer(), postings: [{doc_id, tf}]}`

  ## Examples

      iex> docs = %{1 => ["search", "engine"], 2 => ["search", "algorithm"], 3 => ["engine"]}
      iex> stats = ExNlp.Ranking.IndexHelpers.build_term_stats(docs)
      iex> stats["search"].doc_frequency
      2
      iex> length(stats["search"].postings)
      2
  """
  @spec build_term_stats(%{term() => [String.t()]}, keyword()) :: %{String.t() => term_stats()}
  def build_term_stats(documents, _opts \\ []) when is_map(documents) do
    # Build inverted index with TF
    inverted =
      documents
      |> Enum.reduce(%{}, fn {doc_id, tokens}, acc ->
        token_freqs = Enum.frequencies(tokens)

        Enum.reduce(token_freqs, acc, fn {term, tf}, acc2 ->
          Map.update(acc2, term, [{doc_id, tf}], fn postings ->
            [{doc_id, tf} | postings]
          end)
        end)
      end)

    # Calculate IDF for each term
    corpus = Map.values(documents)

    inverted
    |> Enum.map(fn {term, postings} ->
      # Use BM25 variant of IDF by default for search engines
      idf = TfIdf.inverse_document_frequency(term, corpus, :bm25)

      {term, %{
        idf: idf,
        doc_frequency: length(postings),
        postings: postings
      }}
    end)
    |> Map.new()
  end

  @doc """
  Build term statistics for a single new document.

  Useful for incremental index updates. Returns term frequencies for the document.

  ## Arguments

  - `tokens` - List of tokens in the document

  ## Returns

  Map of `term => term_frequency`

  ## Examples

      iex> tokens = ["search", "engine", "search"]
      iex> ExNlp.Ranking.IndexHelpers.document_term_stats(tokens)
      %{"search" => 2, "engine" => 1}
  """
  @spec document_term_stats([String.t()]) :: %{String.t() => non_neg_integer()}
  def document_term_stats(tokens) when is_list(tokens) do
    Enum.frequencies(tokens)
  end

  @doc """
  Calculate BM25 scores for all documents containing a term.

  Given a term's postings list and corpus statistics, returns scored document IDs.

  ## Arguments

  - `postings` - List of `{doc_id, tf}` tuples
  - `idf` - Pre-computed IDF for the term
  - `corpus_stats` - Corpus statistics (see `CorpusStats`)
  - `opts` - BM25 options (k1, b)

  ## Examples

      iex> postings = [{1, 2}, {2, 1}]
      iex> docs = %{1 => ["search", "engine"], 2 => ["search"]}
      iex> stats = ExNlp.Ranking.CorpusStats.from_documents(docs)
      iex> scores = ExNlp.Ranking.IndexHelpers.score_term_postings(postings, 0.5, stats)
      iex> length(scores)
      2
  """
  @spec score_term_postings(
    [{term(), non_neg_integer()}],
    float(),
    CorpusStats.t(),
    keyword()
  ) :: [{term(), float()}]
  def score_term_postings(postings, idf, %CorpusStats{} = corpus_stats, opts \\ [])
      when is_list(postings) do
    Enum.map(postings, fn {doc_id, tf} ->
      doc_length = Map.get(corpus_stats.doc_lengths, doc_id, 0)

      score = Bm25.score_term(
        tf,
        doc_length,
        idf,
        corpus_stats.avg_doc_length,
        opts
      )

      {doc_id, score}
    end)
  end

  @doc """
  Merge term statistics from multiple sources.

  Useful when merging index segments. Postings are concatenated and
  document frequency is recalculated.

  ## Arguments

  - `term_stats_list` - List of term statistics maps
  - `corpus_stats` - Combined corpus statistics for IDF recalculation

  ## Examples

      iex> stats1 = %{"search" => %{doc_frequency: 1, postings: [{1, 2}], idf: 0.5}}
      iex> stats2 = %{"search" => %{doc_frequency: 1, postings: [{2, 1}], idf: 0.5}}
      iex> docs = %{1 => ["search"], 2 => ["search"]}
      iex> corpus_stats = ExNlp.Ranking.CorpusStats.from_documents(docs)
      iex> merged = ExNlp.Ranking.IndexHelpers.merge_term_stats([stats1, stats2], corpus_stats)
      iex> merged["search"].doc_frequency
      2
  """
  @spec merge_term_stats([%{String.t() => term_stats()}], CorpusStats.t()) :: %{String.t() => term_stats()}
  def merge_term_stats(term_stats_list, %CorpusStats{} = corpus_stats)
      when is_list(term_stats_list) do
    # Combine all postings for each term
    combined =
      term_stats_list
      |> Enum.reduce(%{}, fn term_stats, acc ->
        Enum.reduce(term_stats, acc, fn {term, stats}, acc2 ->
          Map.update(acc2, term, stats.postings, fn existing_postings ->
            existing_postings ++ stats.postings
          end)
        end)
      end)

    # Recalculate IDF based on combined corpus
    # (IDF calculation only needs total_docs and doc_frequency from corpus_stats)

    combined
    |> Enum.map(fn {term, postings} ->
      # Calculate IDF using document frequency from merged postings
      doc_frequency = length(postings)

      # BM25 IDF formula
      idf = :math.log(
        (corpus_stats.total_docs - doc_frequency + 0.5) /
        (doc_frequency + 0.5) + 1.0
      )

      {term, %{
        idf: idf,
        doc_frequency: doc_frequency,
        postings: postings
      }}
    end)
    |> Map.new()
  end

  @doc """
  Extract vocabulary (unique terms) from documents.

  ## Examples

      iex> docs = %{1 => ["search", "engine"], 2 => ["search", "algorithm"]}
      iex> vocab = ExNlp.Ranking.IndexHelpers.extract_vocabulary(docs)
      iex> length(vocab)
      3
      iex> "search" in vocab
      true
  """
  @spec extract_vocabulary(%{term() => [String.t()]}) :: [String.t()]
  def extract_vocabulary(documents) when is_map(documents) do
    documents
    |> Map.values()
    |> List.flatten()
    |> Enum.uniq()
  end

  @doc """
  Calculate term document frequency (number of documents containing each term).

  Returns a map of `term => document_frequency`.

  ## Examples

      iex> docs = %{1 => ["search", "engine"], 2 => ["search", "algorithm"], 3 => ["engine"]}
      iex> df = ExNlp.Ranking.IndexHelpers.document_frequencies(docs)
      iex> df["search"]
      2
      iex> df["engine"]
      2
      iex> df["algorithm"]
      1
  """
  @spec document_frequencies(%{term() => [String.t()]}) :: %{String.t() => non_neg_integer()}
  def document_frequencies(documents) when is_map(documents) do
    documents
    |> Enum.reduce(%{}, fn {_doc_id, tokens}, acc ->
      tokens
      |> Enum.uniq()
      |> Enum.reduce(acc, fn term, acc2 ->
        Map.update(acc2, term, 1, &(&1 + 1))
      end)
    end)
  end
end
