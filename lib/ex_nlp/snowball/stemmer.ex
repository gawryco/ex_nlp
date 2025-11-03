defmodule ExNlp.Snowball.Stemmer do
  @moduledoc """
  Behavior for all Snowball stemmers.

  Each language-specific stemmer implements this behavior to provide
  consistent stemming functionality.
  """

  @doc """
  Stems a word using the language-specific algorithm.

  Returns the stemmed form of the word.
  """
  @callback stem(word :: String.t()) :: String.t()

  @doc """
  Returns the vowels for the language.

  Used for region detection in the stemming algorithm.
  """
  @callback vowels() :: String.t()

  @doc """
  Detects the R1 region in a word.

  R1 is the region after the first consonant following a vowel.
  """
  def r1(word, vowels) do
    chars = String.graphemes(word)
    find_r_region(chars, vowels, 0)
  end

  @doc """
  Detects the R2 region in a word.

  R2 is the region after the first consonant following a vowel in R1.
  """
  def r2(word, vowels) do
    r1_start = r1(word, vowels)

    if r1_start == 0 do
      0
    else
      length = String.length(word)
      if r1_start < length do
        rest = String.slice(word, r1_start, length - r1_start) |> String.graphemes()
        r1_start + find_r_region(rest, vowels, 0)
      else
        0
      end
    end
  end

  # Helper to find R regions - looks for vowel-consonant sequence
  defp find_r_region(chars, vowels, pos) when pos < length(chars) do
    cond do
      pos < length(chars) - 1 ->
        current = Enum.at(chars, pos)
        next = Enum.at(chars, pos + 1)

        if vowel?(current, vowels) and consonant?(next, vowels) do
          pos + 2
        else
          find_r_region(chars, vowels, pos + 1)
        end

      true ->
        0
    end
  end

  defp find_r_region(_chars, _vowels, _pos), do: 0

  @doc """
  Checks if a character is a vowel.
  """
  def vowel?(char, vowels) when is_binary(char) and byte_size(char) > 0 do
    codepoint = String.to_charlist(char) |> List.first()
    vowels |> String.to_charlist() |> Enum.member?(codepoint)
  end

  def vowel?(char, _vowels) when is_binary(char), do: false

  @doc """
  Checks if a character is a consonant.
  """
  def consonant?(char, vowels) when is_binary(char) and byte_size(char) > 0 do
    codepoint = String.to_charlist(char) |> List.first()
    not Enum.member?(String.to_charlist(vowels), codepoint)
  end

  def consonant?(char, _vowels) when is_binary(char), do: false

  @doc """
  Checks if a word ends with a given suffix.
  """
  def ends_with?(word, suffix) when is_binary(word) and is_binary(suffix) do
    String.ends_with?(word, suffix)
  end

  @doc """
  Removes a suffix from a word.
  """
  def remove_suffix(word, suffix) when is_binary(word) and is_binary(suffix) do
    String.replace_suffix(word, suffix, "")
  end

  @doc """
  Checks if a substring exists in a word.
  """
  def contains?(word, substr) when is_binary(word) and is_binary(substr) do
    String.contains?(word, substr)
  end

  @doc """
  Replaces a suffix with another.
  """
  def replace_suffix(word, old_suffix, new_suffix)
      when is_binary(word) and is_binary(old_suffix) and is_binary(new_suffix) do
    if String.ends_with?(word, old_suffix) do
      String.replace_suffix(word, old_suffix, new_suffix)
    else
      word
    end
  end

  @doc """
  Checks if a character at a given position is preceded by a vowel.
  """
  def preceded_by_vowel?(word, pos, vowels) when pos > 0 and pos < byte_size(word) do
    char = String.at(word, pos - 1)
    vowel?(char, vowels)
  end

  def preceded_by_vowel?(_word, _pos, _vowels), do: false

  @doc """
  Checks if a character at a given position is followed by a vowel.
  """
  def followed_by_vowel?(word, pos, vowels) when pos >= 0 and pos < byte_size(word) - 1 do
    char = String.at(word, pos + 1)
    vowel?(char, vowels)
  end

  def followed_by_vowel?(_word, _pos, _vowels), do: false

  @doc """
  Gets the short-form measure of a word.

  A short form in a word is either:
  - A vowel followed by a non-vowel (other than w, x, Y)
  - A consonant followed by a vowel and a non-vowel
  """
  def short?(word, vowels) do
    length = String.length(word)
    r1_start = r1(word, vowels)

    if r1_start == length do
      # Check if R1 region is short
      if length >= 3 do
        c1 = String.at(word, -3)
        v = String.at(word, -2)
        c2 = String.at(word, -1)
        consonant?(c1, vowels) and vowel?(v, vowels) and consonant?(c2, vowels) and not in_r1?(length - 3, r1_start)
      else
        false
      end
    else
      false
    end
  end

  @doc """
  Checks if a position is within the R1 region.
  """
  def in_r1?(pos, r1_start) when pos >= r1_start, do: true
  def in_r1?(_pos, _r1_start), do: false

  @doc """
  Standard RV region for Romance languages (Portuguese, Spanish, Italian, Romanian).

  If the second letter is a consonant, RV is the region after the next following vowel.
  If the first two letters are vowels, RV is the region after the next following consonant.
  Otherwise, RV is the region after the third letter.
  """
  def rv_standard(word, vowels) do
    chars = String.graphemes(word)
    length = length(chars)

    cond do
      length < 2 ->
        0

      # If second letter is consonant, RV is after next vowel
      consonant?(Enum.at(chars, 1), vowels) ->
        find_next_vowel_position(chars, vowels, 2)

      # If first two letters are vowels, RV is after next consonant
      vowel?(Enum.at(chars, 0), vowels) and vowel?(Enum.at(chars, 1), vowels) ->
        find_next_consonant_position(chars, vowels, 2)

      # Otherwise, RV is after third letter
      true ->
        min(3, length)
    end
  end

  defp find_next_vowel_position(chars, vowels, pos) when pos < length(chars) do
    if vowel?(Enum.at(chars, pos), vowels) do
      pos + 1
    else
      find_next_vowel_position(chars, vowels, pos + 1)
    end
  end

  defp find_next_vowel_position(chars, _vowels, _pos), do: length(chars)

  defp find_next_consonant_position(chars, vowels, pos) when pos < length(chars) do
    if consonant?(Enum.at(chars, pos), vowels) do
      pos + 1
    else
      find_next_consonant_position(chars, vowels, pos + 1)
    end
  end

  defp find_next_consonant_position(chars, _vowels, _pos), do: length(chars)
end
