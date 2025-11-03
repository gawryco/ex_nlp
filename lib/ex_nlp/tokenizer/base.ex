defmodule ExNlp.Tokenizer.Base do
  @moduledoc """
  Base module for tokenizer implementations.

  Defines common types and helper functions for tokenizers.
  """

  alias ExNlp.Token

  @typedoc "A token with text, position, and offset information"
  @type token :: Token.t()

  @typedoc "A span representing the start and end offsets of a token"
  @type span :: {non_neg_integer(), non_neg_integer()}

  @doc """
  Converts tokens to spans (start_offset, end_offset tuples).

  Similar to NLTK's span_tokenize method.
  """
  @spec tokens_to_spans([token()]) :: [span()]
  def tokens_to_spans(tokens) when is_list(tokens) do
    Enum.map(tokens, fn token ->
      {token.start_offset, token.end_offset}
    end)
  end

  @doc """
  Extracts just the text from tokens.
  """
  @spec tokens_to_texts([token()]) :: [String.t()]
  def tokens_to_texts(tokens) when is_list(tokens) do
    Enum.map(tokens, fn token -> token.text end)
  end
end
