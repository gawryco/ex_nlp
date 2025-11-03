defmodule ExNlp.Cooccurrence do
  @moduledoc """
  Term co-occurrence analysis.

  This module provides functions for analyzing how terms co-occur in documents,
  useful for building related term networks and understanding term associations.

  ## Examples

      # Build co-occurrence matrix
      iex> corpus = [["cat", "dog"], ["cat", "bird", "dog"], ["bird"]]
      iex> matrix = ExNlp.Cooccurrence.cooccurrence_matrix(corpus)
      iex> matrix["cat"]["dog"]
      2

      # Find co-occurring terms
      iex> corpus = [["cat", "dog"], ["cat", "bird", "dog"]]
      iex> ExNlp.Cooccurrence.cooccurring_terms("cat", corpus, 2)
      [{"dog", 2}, {"bird", 1}]
  """

  @typedoc "A document is a list of tokens"
  @type document :: [String.t()]

  @typedoc "A corpus is a list of documents"
  @type corpus :: [document()]

  @doc """
  Builds a co-occurrence matrix from a corpus.

  Returns a nested map where `matrix[word1][word2]` is the number of times
  word1 and word2 co-occur in the same document.

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat", "bird", "dog"]]
      iex> matrix = ExNlp.Cooccurrence.cooccurrence_matrix(corpus)
      iex> matrix["cat"]["dog"]
      2
      iex> matrix["dog"]["cat"]
      2
  """
  @spec cooccurrence_matrix(corpus()) :: %{String.t() => %{String.t() => non_neg_integer()}}
  def cooccurrence_matrix(corpus) when is_list(corpus) do
    # Build vocabulary
    vocabulary =
      corpus
      |> List.flatten()
      |> Enum.uniq()
      |> Enum.sort()

    # Initialize matrix
    matrix =
      vocabulary
      |> Enum.reduce(%{}, fn word, acc ->
        inner_map = vocabulary |> Enum.reduce(%{}, fn w, inner_acc -> Map.put(inner_acc, w, 0) end)
        Map.put(acc, word, inner_map)
      end)

    # Count co-occurrences
    Enum.reduce(corpus, matrix, fn doc, acc ->
      doc_terms = Enum.uniq(doc)

      for word1 <- doc_terms, word2 <- doc_terms, word1 != word2 do
        {word1, word2}
      end
      |> Enum.reduce(acc, fn {w1, w2}, matrix_acc ->
        update_in(matrix_acc, [Access.key(w1), Access.key(w2)], fn count -> count + 1 end)
      end)
    end)
  end

  @doc """
  Finds terms that co-occur with a given term, sorted by frequency.

  Returns a list of `{term, count}` tuples where count is the number of
  documents where both terms appear.

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat", "bird", "dog"], ["bird"]]
      iex> ExNlp.Cooccurrence.cooccurring_terms("cat", corpus, 10)
      [{"dog", 2}, {"bird", 1}]
  """
  @spec cooccurring_terms(String.t(), corpus(), non_neg_integer()) :: [{String.t(), non_neg_integer()}]
  def cooccurring_terms(term, corpus, limit \\ 10) when is_list(corpus) and is_integer(limit) do
    matrix = cooccurrence_matrix(corpus)

    matrix
    |> Map.get(term, %{})
    |> Enum.reject(fn {co_term, count} -> co_term == term or count == 0 end)
    |> Enum.sort_by(fn {_co_term, count} -> count end, :desc)
    |> Enum.take(limit)
  end

  @doc """
  Calculates mutual information (MI) score for a term pair.

  Mutual information measures how much information about one term is provided
  by knowing the other term. Higher values indicate stronger association.

  ## Examples

      iex> corpus = [["cat", "dog"], ["cat", "dog"], ["cat"], ["dog"]]
      iex> mi = ExNlp.Cooccurrence.mutual_information("cat", "dog", corpus)
      iex> mi > 0.0 and mi < 1.0
      true
  """
  @spec mutual_information(String.t(), String.t(), corpus()) :: float()
  def mutual_information(term1, term2, corpus) when is_list(corpus) do
    total_docs = length(corpus)

    if total_docs == 0 do
      0.0
    else
      # Count documents
      n_both = Enum.count(corpus, fn doc -> term1 in doc and term2 in doc end)
      n_term1 = Enum.count(corpus, fn doc -> term1 in doc end)
      n_term2 = Enum.count(corpus, fn doc -> term2 in doc end)
      n_neither = total_docs - n_term1 - n_term2 + n_both

      # Calculate probabilities
      p_both = n_both / total_docs
      p_term1 = n_term1 / total_docs
      p_term2 = n_term2 / total_docs
      p_neither = n_neither / total_docs

      # Calculate MI (avoid log(0))
      mi = 0.0

      mi =
        if p_both > 0 and p_term1 > 0 and p_term2 > 0 do
          mi + p_both * :math.log(p_both / (p_term1 * p_term2))
        else
          mi
        end

      mi =
        if n_term1 - n_both > 0 do
          p_term1_only = (n_term1 - n_both) / total_docs
          if p_term1_only > 0 and p_term1 > 0 and (total_docs - n_term2) > 0 do
            mi + p_term1_only * :math.log(p_term1_only / (p_term1 * (1 - p_term2)))
          else
            mi
          end
        else
          mi
        end

      mi =
        if n_term2 - n_both > 0 do
          p_term2_only = (n_term2 - n_both) / total_docs
          if p_term2_only > 0 and (total_docs - n_term1) > 0 and p_term2 > 0 do
            mi + p_term2_only * :math.log(p_term2_only / ((1 - p_term1) * p_term2))
          else
            mi
          end
        else
          mi
        end

      mi =
        if p_neither > 0 and (1 - p_term1) > 0 and (1 - p_term2) > 0 do
          mi + p_neither * :math.log(p_neither / ((1 - p_term1) * (1 - p_term2)))
        else
          mi
        end

      mi
    end
  end

  @doc """
  Calculates co-occurrence within a sliding window.

  Returns a map of term pairs to their co-occurrence count within the window.

  ## Options

  - `:window_size` - Size of the sliding window in tokens (default: 5)

  ## Examples

      iex> corpus = [["the", "quick", "brown", "fox", "jumps"]]
      iex> matrix = ExNlp.Cooccurrence.window_cooccurrence(corpus, window_size: 2)
      iex> matrix["quick"]["brown"]
      1
  """
  @spec window_cooccurrence(corpus(), keyword()) :: %{String.t() => %{String.t() => non_neg_integer()}}
  def window_cooccurrence(corpus, opts \\ []) when is_list(corpus) do
    window_size = Keyword.get(opts, :window_size, 5)

    Enum.reduce(corpus, %{}, fn doc, acc ->
      window_cooccurrence_doc(doc, window_size, acc)
    end)
  end

  defp window_cooccurrence_doc(doc, window_size, acc) do
    doc_length = length(doc)

    Enum.reduce(0..(doc_length - 1), acc, fn i, doc_acc ->
      window_end = min(i + window_size, doc_length)
      window_terms = Enum.slice(doc, i, window_end - i)
      unique_terms = Enum.uniq(window_terms)

      for term1 <- unique_terms, term2 <- unique_terms, term1 != term2 do
        {term1, term2}
      end
      |> Enum.reduce(doc_acc, fn {w1, w2}, window_acc ->
        update_in(window_acc, [Access.key(w1, %{}), Access.key(w2, 0)], fn count -> count + 1 end)
      end)
    end)
  end
end
