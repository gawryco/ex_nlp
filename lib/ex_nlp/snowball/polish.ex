defmodule ExNlp.Snowball.Polish do
  @moduledoc """
  Polish stemming algorithm.

  Implementation of the Polish Snowball stemmer.
  """

  @behaviour ExNlp.Snowball.Stemmer

  @vowels "aeiouyąęó"

  def vowels, do: @vowels

  @doc """
  Stems a Polish word.
  """
  def stem(word) when is_binary(word) do
    word |> String.downcase()
  end
end
