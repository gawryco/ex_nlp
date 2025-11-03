defmodule ExNlp.Filter.Length do
  @moduledoc """
  Length-based token filtering.

  Filters tokens based on minimum and maximum length constraints.
  """

  alias ExNlp.Token

  @typedoc "A token struct"
  @type token :: Token.t()

  @doc """
  Removes tokens shorter than the specified minimum length.

  ## Examples

      iex> tokens = [%ExNlp.Token{text: "a"}, %ExNlp.Token{text: "an"}, %ExNlp.Token{text: "the"}]
      iex> ExNlp.Filter.Length.minimum(tokens, 2)
      [%ExNlp.Token{text: "an"}, %ExNlp.Token{text: "the"}]
  """
  @spec minimum([token()], non_neg_integer()) :: [token()]
  def minimum(tokens, min_len \\ 2) when is_list(tokens) and is_integer(min_len) do
    Enum.filter(tokens, fn %Token{} = token ->
      String.length(token.text) >= min_len
    end)
  end

  @doc """
  Removes tokens longer than the specified maximum length.

  ## Examples

      iex> tokens = [%ExNlp.Token{text: "short"}, %ExNlp.Token{text: "verylongword"}]
      iex> ExNlp.Filter.Length.maximum(tokens, 5)
      [%ExNlp.Token{text: "short"}]
  """
  @spec maximum([token()], non_neg_integer()) :: [token()]
  def maximum(tokens, max_len \\ 50) when is_list(tokens) and is_integer(max_len) do
    Enum.filter(tokens, fn %Token{} = token ->
      String.length(token.text) <= max_len
    end)
  end
end
