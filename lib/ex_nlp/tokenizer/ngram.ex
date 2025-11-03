defmodule ExNlp.Tokenizer.Ngram do
  @moduledoc """
  Character n-gram tokenizer - generates character-level n-grams.

  Useful for fuzzy matching and approximate string matching. Similar to
  character n-gram tokenizers used in various NLP libraries.

  ## Examples

      iex> ExNlp.Tokenizer.Ngram.tokenize("hello", 2, 2)
      [
        %ExNlp.Token{text: "he", position: 0, start_offset: 0, end_offset: 2},
        %ExNlp.Token{text: "el", position: 1, start_offset: 1, end_offset: 3},
        %ExNlp.Token{text: "ll", position: 2, start_offset: 2, end_offset: 4},
        %ExNlp.Token{text: "lo", position: 3, start_offset: 3, end_offset: 5}
      ]

      iex> ExNlp.Tokenizer.Ngram.tokenize("hello", 2, 3)
      [
        %ExNlp.Token{text: "he", position: 0, start_offset: 0, end_offset: 2},
        %ExNlp.Token{text: "el", position: 1, start_offset: 1, end_offset: 3},
        %ExNlp.Token{text: "ll", position: 2, start_offset: 2, end_offset: 4},
        %ExNlp.Token{text: "lo", position: 3, start_offset: 3, end_offset: 5},
        %ExNlp.Token{text: "hel", position: 4, start_offset: 0, end_offset: 3},
        %ExNlp.Token{text: "ell", position: 5, start_offset: 1, end_offset: 4},
        %ExNlp.Token{text: "llo", position: 6, start_offset: 2, end_offset: 5}
      ]
  """

  alias ExNlp.{Token, Tokenizer.Base}

  @type token :: Base.token()
  @type span :: Base.span()



  @spec tokenize(String.t(), pos_integer(), pos_integer()) :: [token()]
  def tokenize(text, min_gram \\ 2, max_gram \\ 3)
      when is_binary(text) and is_integer(min_gram) and is_integer(max_gram) and
             min_gram > 0 and max_gram >= min_gram do
    text
    |> String.graphemes()
    |> generate_ngrams(min_gram, max_gram)
    |> Enum.with_index()
    |> Enum.map(fn {token, position} ->
      # Calculate approximate offset for n-grams
      start_offset = find_ngram_offset(text, token, position)
      end_offset = start_offset + String.length(token)

      %Token{
        text: token,
        position: position,
        start_offset: start_offset,
        end_offset: end_offset
      }
    end)
  end

  @doc """
  Tokenizes text and returns just the text strings (no Token structs).

  More efficient when you don't need position or offset information.

  ## Examples

      iex> ExNlp.Tokenizer.Ngram.tokenize_text("hello", 2, 2)
      ["he", "el", "ll", "lo"]
  """
  @spec tokenize_text(String.t(), pos_integer(), pos_integer()) :: [String.t()]
  def tokenize_text(text, min_gram \\ 2, max_gram \\ 3) when is_binary(text) do
    text
    |> String.graphemes()
    |> generate_ngrams(min_gram, max_gram)
  end

  @doc """
  Returns spans (start_offset, end_offset) for tokens.

  Similar to NLTK's span_tokenize method, but not very optimized.
  """
  @spec span_tokenize(String.t(), pos_integer(), pos_integer()) :: [span()]
  def span_tokenize(text, min_gram \\ 2, max_gram \\ 3) when is_binary(text) do
    text
    |> tokenize(min_gram, max_gram)
    |> Base.tokens_to_spans()
  end

  # Private helpers

  defp generate_ngrams(graphemes, min_gram, max_gram) do
    length = Enum.count(graphemes)

    if length < min_gram do
      []
    else
      do_generate_ngrams(graphemes, min_gram, max_gram, length, [])
    end
  end

  # Tail-recursive n-gram generation
  # Iterates through n values (min_gram to max_gram)
  defp do_generate_ngrams(_graphemes, n, max_gram, _length, acc) when n > max_gram do
    Enum.reverse(acc)
  end

  defp do_generate_ngrams(graphemes, n, max_gram, length, acc) when n > length do
    # Skip n values larger than the text length
    do_generate_ngrams(graphemes, n + 1, max_gram, length, acc)
  end

  defp do_generate_ngrams(graphemes, n, max_gram, length, acc) do
    # Generate all n-grams for current n value, then move to next n
    new_acc = generate_ngrams_for_n(graphemes, n, length - n, 0, acc)
    do_generate_ngrams(graphemes, n + 1, max_gram, length, new_acc)
  end

  # Tail-recursive generation of n-grams for a specific n value
  # Iterates through all starting positions i
  defp generate_ngrams_for_n(_graphemes, _n, max_i, i, acc) when i > max_i do
    acc
  end

  defp generate_ngrams_for_n(graphemes, n, max_i, i, acc) do
    # Extract n-gram starting at position i
    ngram = graphemes
    |> Enum.slice(i, n)
    |> Enum.join()

    # Continue with next starting position
    generate_ngrams_for_n(graphemes, n, max_i, i + 1, [ngram | acc])
  end

  defp find_ngram_offset(text, token, position) do
    # For n-grams, find the first occurrence of the token
    # This is approximate since multiple n-grams can overlap
    case String.split(text, token, parts: 2) do
      [before, _] ->
        String.length(before)
      _ ->
        # Fallback: estimate based on position
        min(position, String.length(text) - String.length(token))
    end
  end
end
