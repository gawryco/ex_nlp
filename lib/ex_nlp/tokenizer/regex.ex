defmodule ExNlp.Tokenizer.Regex do
  @moduledoc """
  Regex tokenizer - extracts tokens matching a regular expression pattern.

  Similar to NLTK's RegexpTokenizer. Useful for extracting specific patterns
  from text (e.g., words, numbers, emails).

  ## Examples

      iex> ExNlp.Tokenizer.Regex.tokenize("Hello123 world456", ~r/\\w+/)
      [
        %ExNlp.Token{text: "Hello123", position: 0, start_offset: 0, end_offset: 8},
        %ExNlp.Token{text: "world456", position: 1, start_offset: 9, end_offset: 17}
      ]

      iex> ExNlp.Tokenizer.Regex.tokenize("abc def ghi", ~r/[a-c]+/)
      [%ExNlp.Token{text: "abc", position: 0, start_offset: 0, end_offset: 3}]

      iex> ExNlp.Tokenizer.Regex.span_tokenize("Hello world", ~r/\\w+/)
      [{0, 5}, {6, 11}]
  """

  alias ExNlp.{Token, Tokenizer.Base}

  @type token :: Base.token()
  @type span :: Base.span()

  @doc """
  Tokenizes text using a regex pattern to match tokens.

  ## Arguments

  - `text` - The text to tokenize
  - `pattern` - A regex pattern or string to match tokens
  """
  @spec tokenize(String.t(), Regex.t() | String.t()) :: [token()]
  def tokenize(text, pattern) when is_binary(text) do

    do_tokenize(text, pattern)
    |> Enum.with_index()
    |> Enum.map(fn {[{offset, length}], position} ->
      token_text = binary_part(text, offset, length)

      %Token{
        text: token_text,
        position: position,
        start_offset: offset,
        end_offset: offset + length
      }
    end)
  end

  def do_tokenize(text, pattern) when is_binary(text) do
    pattern_regex =
      case pattern do
        %Regex{} = regex -> regex
        str when is_binary(str) -> Regex.compile!(str)
      end

      pattern_regex
    |> Regex.scan(text, return: :index)

  end

  @doc """
  Tokenizes text and returns just the text strings (no Token structs).

  More efficient when you don't need position or offset information.

  ## Examples

      iex> ExNlp.Tokenizer.Regex.tokenize_text("Hello123 world456", ~r/\\w+/)
      ["Hello123", "world456"]
  """
  @spec tokenize_text(String.t(), Regex.t() | String.t()) :: [String.t()]
  def tokenize_text(text, pattern) when is_binary(text) do
    text
    |> do_tokenize(pattern)
    |> Enum.map(fn [{offset, length}] ->
      text_part = binary_part(text, offset, length)
      text_part
    end)
    |> IO.inspect()
  end

  @doc """
  Returns spans (start_offset, end_offset) for tokens.

  Similar to NLTK's span_tokenize method.
  """
  @spec span_tokenize(String.t(), Regex.t() | String.t()) :: [span()]
  def span_tokenize(text, pattern) when is_binary(text) do
    text
    |> tokenize(pattern)
    |> Base.tokens_to_spans()
  end
end
