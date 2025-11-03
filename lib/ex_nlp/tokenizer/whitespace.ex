defmodule ExNlp.Tokenizer.Whitespace do
  @moduledoc """
  Whitespace tokenizer - splits text only on whitespace boundaries.

  Preserves punctuation within tokens. Similar to NLTK's WhitespaceTokenizer.

  ## Examples

      iex> ExNlp.Tokenizer.Whitespace.tokenize("Hello world")
      [
        %ExNlp.Token{text: "Hello", position: 0, start_offset: 0, end_offset: 5},
        %ExNlp.Token{text: "world", position: 1, start_offset: 6, end_offset: 11}
      ]

      iex> ExNlp.Tokenizer.Whitespace.tokenize("Hello, world!")
      [
        %ExNlp.Token{text: "Hello,", position: 0, start_offset: 0, end_offset: 6},
        %ExNlp.Token{text: "world!", position: 1, start_offset: 7, end_offset: 13}
      ]

      iex> ExNlp.Tokenizer.Whitespace.span_tokenize("Hello world")
      [{0, 5}, {6, 11}]
  """

  alias ExNlp.{Token, Tokenizer.Base}

  @type token :: Base.token()
  @type span :: Base.span()

  @doc """
  Tokenizes text by splitting on whitespace only.

  Uses character-by-character iteration (more precise with offsets).
  """
  @spec tokenize(String.t()) :: [token()]
  def tokenize(text) when is_binary(text) do
    text
    |> do_tokenize(0, 0, [], "", 0)
    |> Enum.reverse()
  end

  @doc """
  Fast tokenization using String.split.

  This version uses `String.split/2` which is typically faster than
  character-by-character iteration, but may handle some edge cases
  differently (e.g., multiple consecutive spaces).

  ## Examples

      iex> ExNlp.Tokenizer.Whitespace.tokenize_fast("Hello world")
      [
        %ExNlp.Token{text: "Hello", position: 0, start_offset: 0, end_offset: 5},
        %ExNlp.Token{text: "world", position: 1, start_offset: 6, end_offset: 11}
      ]

      iex> ExNlp.Tokenizer.Whitespace.tokenize_fast("Hello  world")
      [
        %ExNlp.Token{text: "Hello", position: 0, start_offset: 0, end_offset: 5},
        %ExNlp.Token{text: "world", position: 1, start_offset: 7, end_offset: 12}
      ]
  """
  @spec tokenize_fast(String.t()) :: [token()]
  def tokenize_fast(text) when is_binary(text) do
    parts = String.split(text, " ")
    do_tokenize_fast(parts, text, 0, 0, [])
  end

  @doc """
  Tokenizes text and returns just the text strings (no Token structs).

  More efficient when you don't need position or offset information.

  ## Examples

      iex> ExNlp.Tokenizer.Whitespace.tokenize_text("Hello world")
      ["Hello", "world"]

      iex> ExNlp.Tokenizer.Whitespace.tokenize_text("Hello, world!")
      ["Hello,", "world!"]
  """
  @spec tokenize_text(String.t()) :: [String.t()]
  def tokenize_text(text) when is_binary(text) do
    text
    |> tokenize()
    |> Base.tokens_to_texts()
  end

  @doc """
  Fast text-only tokenization using String.split.

  Returns just strings without creating Token structs.

  ## Examples

      iex> ExNlp.Tokenizer.Whitespace.tokenize_text_fast("Hello world")
      ["Hello", "world"]
  """
  @spec tokenize_text_fast(String.t()) :: [String.t()]
  def tokenize_text_fast(text) when is_binary(text) do
    text
    |> String.split(" ")
    |> Enum.filter(&(&1 != ""))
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

  @doc """
  Fast span tokenization using String.split.
  """
  @spec span_tokenize_fast(String.t()) :: [span()]
  def span_tokenize_fast(text) when is_binary(text) do
    text
    |> tokenize_fast()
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

        # Only split on whitespace
        if String.match?(char, ~r/\s/) do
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
          # Preserve original case and punctuation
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

  # Fast tokenization using String.split
  defp do_tokenize_fast([], _original_text, _current_offset, _position, acc) do
    Enum.reverse(acc)
  end

  defp do_tokenize_fast(["" | rest], original_text, current_offset, position, acc) do
    # Empty string from multiple consecutive spaces - find next non-space
    # This means we're already at a space, so find where the next token starts
    next_offset = find_next_token_start(original_text, current_offset)
    do_tokenize_fast(rest, original_text, next_offset, position, acc)
  end

  defp do_tokenize_fast([part | rest], original_text, current_offset, position, acc) do
    # Find this token in the original text starting from current_offset
    remaining = if current_offset < byte_size(original_text) do
      binary_part(original_text, current_offset, byte_size(original_text) - current_offset)
    else
      ""
    end

    case find_token_in_text(part, remaining, current_offset) do
      {start_byte, end_byte} ->
        token = %Token{
          text: part,
          position: position,
          start_offset: start_byte,
          end_offset: end_byte
        }

        # Next token starts after this one (skip trailing spaces)
        next_offset = find_next_token_start(original_text, end_byte)
        do_tokenize_fast(rest, original_text, next_offset, position + 1, [token | acc])

      nil ->
        # Token not found (shouldn't happen) - skip it
        do_tokenize_fast(rest, original_text, current_offset, position, acc)
    end
  end

  # Find token in text starting from a given offset
  defp find_token_in_text(token, text, start_offset) when is_binary(text) and is_binary(token) do
    case String.split(text, token, parts: 2) do
      [before, _after] ->
        # Token found - calculate byte offsets
        before_bytes = byte_size(before)
        start_byte = start_offset + before_bytes
        end_byte = start_byte + byte_size(token)
        {start_byte, end_byte}

      _ ->
        # Token not found
        nil
    end
  end

  # Find the start of the next token after a given byte offset
  defp find_next_token_start(text, byte_offset) do
    if byte_offset >= byte_size(text) do
      byte_size(text)
    else
      remaining = binary_part(text, byte_offset, byte_size(text) - byte_offset)

      case Regex.run(~r/\S/, remaining, return: :index) do
        [{pos, _}] ->
          byte_offset + pos

        nil ->
          byte_size(text)
      end
    end
  end
end
