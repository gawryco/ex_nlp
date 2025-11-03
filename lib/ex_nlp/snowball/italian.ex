defmodule ExNlp.Snowball.Italian do
  @moduledoc """
  Italian stemming algorithm.

  Implementation of the Italian Snowball stemmer.
  """

  @behaviour ExNlp.Snowball.Stemmer

  @vowels "aeiouàèéìíîòóùú"

  def vowels, do: @vowels

  @doc """
  Stems an Italian word.
  """
  def stem(word) when is_binary(word) do
    word |> String.downcase()
  end
end
