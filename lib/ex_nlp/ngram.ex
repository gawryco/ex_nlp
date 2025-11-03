defmodule ExNlp.Ngram do
  @moduledoc """
  Word-level n-gram generation.

  This module generates word n-grams from tokenized text, useful for phrase
  matching and language modeling. Note: This is separate from `Tokenizer.Ngram`
  which generates character-level n-grams for tokenization.

  ## Examples

      # Generate bigrams and trigrams
      iex> tokens = ["the", "quick", "brown", "fox"]
      iex> ExNlp.Ngram.word_ngrams(tokens, 2, 3)
      ["the quick", "quick brown", "brown fox", "the quick brown", "quick brown fox"]

      # Convenience functions
      iex> ExNlp.Ngram.bigrams(["the", "quick", "brown"])
      ["the quick", "quick brown"]

      iex> ExNlp.Ngram.trigrams(["the", "quick", "brown", "fox"])
      ["the quick brown", "quick brown fox"]
  """

  @typedoc "A token is a string"
  @type token :: String.t()

  @doc """
  Generates word n-grams of specified lengths.

  Returns a list of n-gram strings (space-separated words) for all n values
  from `min_gram` to `max_gram` inclusive.

  ## Examples

      iex> ExNlp.Ngram.word_ngrams(["the", "quick", "brown"], 2, 2)
      ["the quick", "quick brown"]

      iex> ExNlp.Ngram.word_ngrams(["the", "quick", "brown", "fox"], 2, 3)
      ["the quick", "quick brown", "brown fox", "the quick brown", "quick brown fox"]
  """
  @spec word_ngrams([token()], pos_integer(), pos_integer()) :: [String.t()]
  def word_ngrams(tokens, min_gram, max_gram)
      when is_list(tokens) and is_integer(min_gram) and is_integer(max_gram) and
             min_gram > 0 and max_gram >= min_gram do
    tokens_length = length(tokens)

    if tokens_length < min_gram do
      []
    else
      do_word_ngrams(tokens, min_gram, max_gram, tokens_length, [])
    end
  end

  # Tail-recursive n-gram generation
  # Iterates through n values (min_gram to max_gram)
  defp do_word_ngrams(_tokens, n, max_gram, _length, acc) when n > max_gram do
    Enum.reverse(acc)
  end

  defp do_word_ngrams(tokens, n, max_gram, length, acc) when n > length do
    # Skip n values larger than the token list length
    do_word_ngrams(tokens, n + 1, max_gram, length, acc)
  end

  defp do_word_ngrams(tokens, n, max_gram, length, acc) do
    # Generate all n-grams for current n value, then move to next n
    new_acc = generate_ngrams_for_n(tokens, n, length - n, 0, acc)
    do_word_ngrams(tokens, n + 1, max_gram, length, new_acc)
  end

  # Tail-recursive generation of n-grams for a specific n value
  # Iterates through all starting positions i
  defp generate_ngrams_for_n(_tokens, _n, max_i, i, acc) when i > max_i do
    acc
  end

  defp generate_ngrams_for_n(tokens, n, max_i, i, acc) do
    # Extract n-gram starting at position i
    ngram = tokens
    |> Enum.slice(i, n)
    |> Enum.join(" ")

    # Continue with next starting position
    generate_ngrams_for_n(tokens, n, max_i, i + 1, [ngram | acc])
  end

  @doc """
  Generates word n-grams with position tracking.

  Returns a list of `{n_gram, position}` tuples where position is the starting
  index of the n-gram in the token list.

  ## Examples

      iex> ExNlp.Ngram.word_ngrams_with_position(["the", "quick", "brown"], 2, 2)
      [{0, "the quick"}, {1, "quick brown"}]
  """
  @spec word_ngrams_with_position([token()], pos_integer(), pos_integer()) ::
          [{non_neg_integer(), String.t()}]
  def word_ngrams_with_position(tokens, min_gram, max_gram)
      when is_list(tokens) and is_integer(min_gram) and is_integer(max_gram) and
             min_gram > 0 and max_gram >= min_gram do
    tokens_length = length(tokens)

    if tokens_length < min_gram do
      []
    else
      do_word_ngrams_with_position(tokens, min_gram, max_gram, tokens_length, [])
    end
  end

  defp do_word_ngrams_with_position(_tokens, n, max_gram, _length, acc) when n > max_gram do
    Enum.reverse(acc)
  end

  defp do_word_ngrams_with_position(tokens, n, max_gram, length, acc) when n > length do
    do_word_ngrams_with_position(tokens, n + 1, max_gram, length, acc)
  end

  defp do_word_ngrams_with_position(tokens, n, max_gram, length, acc) do
    new_acc = generate_ngrams_for_n_with_position(tokens, n, length - n, 0, acc)
    do_word_ngrams_with_position(tokens, n + 1, max_gram, length, new_acc)
  end

  defp generate_ngrams_for_n_with_position(_tokens, _n, max_i, i, acc) when i > max_i do
    acc
  end

  defp generate_ngrams_for_n_with_position(tokens, n, max_i, i, acc) do
    ngram = tokens
    |> Enum.slice(i, n)
    |> Enum.join(" ")

    generate_ngrams_for_n_with_position(tokens, n, max_i, i + 1, [{i, ngram} | acc])
  end

  @doc """
  Generates bigrams (2-grams) from tokens.

  ## Examples

      iex> ExNlp.Ngram.bigrams(["the", "quick", "brown"])
      ["the quick", "quick brown"]
  """
  @spec bigrams([token()]) :: [String.t()]
  def bigrams(tokens), do: word_ngrams(tokens, 2, 2)

  @doc """
  Generates trigrams (3-grams) from tokens.

  ## Examples

      iex> ExNlp.Ngram.trigrams(["the", "quick", "brown", "fox"])
      ["the quick brown", "quick brown fox"]
  """
  @spec trigrams([token()]) :: [String.t()]
  def trigrams(tokens), do: word_ngrams(tokens, 3, 3)

  @doc """
  Generates fourgrams (4-grams) from tokens.

  ## Examples

      iex> ExNlp.Ngram.fourgrams(["the", "quick", "brown", "fox", "jumps"])
      ["the quick brown fox", "quick brown fox jumps"]
  """
  @spec fourgrams([token()]) :: [String.t()]
  def fourgrams(tokens), do: word_ngrams(tokens, 4, 4)
end
