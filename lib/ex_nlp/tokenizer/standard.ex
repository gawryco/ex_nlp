defmodule ExNlp.Tokenizer.Standard do
  @moduledoc """
  Standard word tokenizer - splits text on whitespace and punctuation.

  Preserves original case. Similar to NLTK's wordpunct_tokenize or
  improved TreebankWordTokenizer.

  ## Examples

      iex> ExNlp.Tokenizer.Standard.tokenize("Hello, world!")
      [
        %ExNlp.Token{text: "Hello", position: 0, start_offset: 0, end_offset: 5},
        %ExNlp.Token{text: "world", position: 1, start_offset: 7, end_offset: 12}
      ]

      iex> ExNlp.Tokenizer.Standard.span_tokenize("Hello, world!")
      [{0, 5}, {7, 12}]
  """

  alias ExNlp.{Token, Tokenizer.Base}

  @type token :: Base.token()
  @type span :: Base.span()

  @doc """
  Tokenizes text by splitting on whitespace and punctuation.
  Preserves original case.
  """
  @spec tokenize(String.t()) :: [token()]
  def tokenize(text) when is_binary(text) do
    text
    |> do_tokenize(0, 0, [], "", 0)
    |> Enum.reverse()
  end

  @doc """
  Tokenizes text and returns just the text strings (no Token structs).

  More efficient when you don't need position or offset information.
  Similar to NLTK's `word_tokenize()`.

  ## Examples

      iex> ExNlp.Tokenizer.Standard.tokenize_text("Hello, world!")
      ["Hello", "world"]
  """
  @spec tokenize_text(String.t()) :: [String.t()]
  def tokenize_text(text) when is_binary(text) do
    text
    |> tokenize()
    |> Base.tokens_to_texts()
  end

  @doc """
  Returns spans (start_offset, end_offset) for tokens.

  Similar to NLTK's span_tokenize method.
  """
  @spec span_tokenize(String.t()) :: [span()]
  def span_tokenize(text) when is_binary(text) do
    text
    |> tokenize()
    |> Base.tokens_to_spans()
  end

  # Private implementation

  defp do_tokenize(<<>>, offset, position, acc, current, current_bytes) do
    if current != "" do
      token = %Token{
        text: current,
        position: position,
        start_offset: offset - current_bytes,
        end_offset: offset
      }

      [token | acc]
    else
      acc
    end
  end

  defp do_tokenize(text, offset, position, acc, current, current_bytes) do
    case String.next_grapheme(text) do
      {char, rest} ->
        char_bytes = byte_size(char)

        # Split on whitespace or punctuation
        if String.match?(char, ~r/[\s\p{P}]/) do
          new_acc =
            if current != "" do
              token = %Token{
                text: current,
                position: position,
                start_offset: offset - current_bytes,
                end_offset: offset
              }

              [token | acc]
            else
              acc
            end

          new_position = if current != "", do: position + 1, else: position
          do_tokenize(rest, offset + char_bytes, new_position, new_acc, "", 0)
        else
          # Keep original character case
          do_tokenize(
            rest,
            offset + char_bytes,
            position,
            acc,
            current <> char,
            current_bytes + char_bytes
          )
        end

      nil ->
        do_tokenize(<<>>, offset, position, acc, current, current_bytes)
    end
  end
end
