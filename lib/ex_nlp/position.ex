defmodule ExNlp.Position do
  @moduledoc """
  Position tracking utilities for phrase and proximity search.

  This module provides functions to track word positions in tokenized text,
  enabling phrase matching and proximity-based search queries.

  ## Examples

      # Get positions of a word
      iex> tokens = ["the", "quick", "brown", "fox", "quick"]
      iex> ExNlp.Position.word_positions(tokens, "quick")
      [1, 4]

      # Find phrase positions
      iex> tokens = ["the", "quick", "brown", "fox"]
      iex> ExNlp.Position.phrase_positions(tokens, ["quick", "brown"])
      [1]

      # Check proximity
      iex> tokens = ["the", "quick", "brown", "fox"]
      iex> ExNlp.Position.proximity(tokens, "quick", "fox", 3)
      true
  """

  @typedoc "A token can be a string or a map with at least a `:text` field"
  @type token :: String.t() | %{required(:text) => String.t()}

  @doc """
  Returns all positions where a word appears in a token list.

  Positions are 0-indexed.

  ## Examples

      iex> ExNlp.Position.word_positions(["the", "quick", "brown", "the"], "the")
      [0, 3]

      iex> ExNlp.Position.word_positions(["the", "quick", "brown"], "fox")
      []
  """
  @spec word_positions([token()], String.t()) :: [non_neg_integer()]
  def word_positions(tokens, word) when is_list(tokens) and is_binary(word) do
    word_lower = String.downcase(word)

    tokens
    |> Enum.with_index()
    |> Enum.filter(fn {token, _index} ->
      token_text = extract_text(token)
      String.downcase(token_text) == word_lower
    end)
    |> Enum.map(fn {_token, index} -> index end)
  end

  @doc """
  Creates a map of words to their positions.

  Returns a map where keys are words and values are lists of positions.

  ## Examples

      iex> ExNlp.Position.position_map(["the", "quick", "brown", "the"])
      %{"brown" => [2], "quick" => [1], "the" => [0, 3]}
  """
  @spec position_map([token()]) :: %{String.t() => [non_neg_integer()]}
  def position_map(tokens) when is_list(tokens) do
    tokens
    |> Enum.with_index()
    |> Enum.reduce(%{}, fn {token, index}, acc ->
      word = extract_text(token) |> String.downcase()
      Map.update(acc, word, [index], fn positions -> [index | positions] end)
    end)
    |> Enum.map(fn {word, positions} -> {word, Enum.reverse(positions)} end)
    |> Map.new()
  end

  @doc """
  Finds all positions where a phrase (sequence of words) appears.

  Returns the starting positions of the phrase.

  ## Examples

      iex> ExNlp.Position.phrase_positions(["the", "quick", "brown", "fox", "quick", "brown"], ["quick", "brown"])
      [1, 4]

      iex> ExNlp.Position.phrase_positions(["the", "quick", "brown"], ["fox", "the"])
      []
  """
  @spec phrase_positions([token()], [String.t()]) :: [non_neg_integer()]
  def phrase_positions(tokens, phrase) when is_list(tokens) and is_list(phrase) do
    phrase_lower = Enum.map(phrase, &String.downcase/1)
    tokens_lower = Enum.map(tokens, &extract_text/1) |> Enum.map(&String.downcase/1)

    do_phrase_positions(tokens_lower, phrase_lower, 0, [])
  end

  defp do_phrase_positions(_tokens, _phrase, _index, acc) when length(acc) > 0 and length(acc) > 1000,
    do: Enum.reverse(acc)

  defp do_phrase_positions(tokens, phrase, index, acc) do
    case find_phrase_at(tokens, phrase, index) do
      nil ->
        Enum.reverse(acc)

      position ->
        do_phrase_positions(tokens, phrase, position + 1, [position | acc])
    end
  end

  defp find_phrase_at(_tokens, _phrase, start_index) when start_index < 0, do: nil

  defp find_phrase_at(tokens, phrase, start_index) do
    phrase_len = length(phrase)
    tokens_len = length(tokens)

    if start_index + phrase_len > tokens_len do
      nil
    else
      candidate = Enum.slice(tokens, start_index, phrase_len)

      if candidate == phrase do
        start_index
      else
        find_phrase_at(tokens, phrase, start_index + 1)
      end
    end
  end

  @doc """
  Checks if two terms occur within N tokens of each other.

  Returns `true` if the terms are within the specified distance, `false` otherwise.

  ## Examples

      iex> ExNlp.Position.proximity(["the", "quick", "brown", "fox"], "quick", "fox", 3)
      true

      iex> ExNlp.Position.proximity(["the", "quick", "brown", "fox"], "quick", "fox", 1)
      false
  """
  @spec proximity([token()], String.t(), String.t(), non_neg_integer()) :: boolean()
  def proximity(tokens, term1, term2, max_distance) when is_list(tokens) and is_integer(max_distance) do
    positions1 = word_positions(tokens, term1)
    positions2 = word_positions(tokens, term2)

    Enum.any?(positions1, fn pos1 ->
      Enum.any?(positions2, fn pos2 ->
        abs(pos1 - pos2) <= max_distance
      end)
    end)
  end

  # Helper to extract text from either string or token map
  defp extract_text(text) when is_binary(text), do: text
  defp extract_text(%{text: text}), do: text
end
