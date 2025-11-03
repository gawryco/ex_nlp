defmodule ExNlp.Tokenizer.Keyword do
  @moduledoc """
  Keyword tokenizer - treats entire input as a single token.

  Useful for exact match searches. Similar to keyword tokenizers in NLTK.

  ## Examples

      iex> ExNlp.Tokenizer.Keyword.tokenize("Hello world")
      [%ExNlp.Token{text: "Hello world", position: 0, start_offset: 0, end_offset: 11}]

      iex> ExNlp.Tokenizer.Keyword.span_tokenize("Hello world")
      [{0, 11}]
  """

  alias ExNlp.{Token, Tokenizer.Base}

  @type token :: Base.token()
  @type span :: Base.span()

  @doc """
  Tokenizes text by treating the entire input as a single token.
  """
  @spec tokenize(String.t()) :: [token()]
  def tokenize(text) when is_binary(text) do
    [
      %Token{
        text: text,
        position: 0,
        start_offset: 0,
        end_offset: byte_size(text)
      }
    ]
  end

  @doc """
  Tokenizes text and returns just the text strings (no Token structs).

  Returns a single-element list with the entire input text.

  ## Examples

      iex> ExNlp.Tokenizer.Keyword.tokenize_text("Hello world")
      ["Hello world"]
  """
  @spec tokenize_text(String.t()) :: [String.t()]
  def tokenize_text(text) when is_binary(text) do
    [text]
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
end
