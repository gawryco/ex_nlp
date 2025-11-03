defmodule ExNlp.Snowball.German do
  @moduledoc """
  German Snowball stemmer.

  Implementation based on the NLTK Snowball algorithm:
  http://snowball.tartarus.org/algorithms/german/stemmer.html
  """

  @behaviour ExNlp.Snowball.Stemmer

  @vowels "aeiouyäöü"
  @s_ending "bdfghklmnrt"
  @st_ending "bdfghklmnt"

  @step1_suffixes ["ern", "em", "er", "en", "es", "e", "s"]
  @step2_suffixes ["est", "en", "er", "st"]
  @step3_suffixes ["isch", "lich", "heit", "keit", "end", "ung", "ig", "ik"]

  @impl true
  def vowels, do: @vowels

  @impl true
  def stem(word) when is_binary(word) do
    word = String.downcase(word)

    if String.length(word) <= 2 do
      word
    else
      word
      |> prelude()
      |> stem_impl()
      |> postlude()
    end
  end

  defp stem_impl(word) do
    # Calculate R1 and R2
    {r1, r2} = calculate_regions(word)

    # Apply steps
    {word, r1, r2} = step1(word, r1, r2)
    {word, r1, r2} = step2(word, r1, r2)
    word = step3(word, r1, r2)

    word
  end

  # Prelude: Replace ß and mark u/y between vowels as uppercase
  defp prelude(word) do
    # Replace ß with ss
    word = String.replace(word, "ß", "ss")

    # Mark u and y between vowels as uppercase
    graphemes = String.graphemes(word)
    len = length(graphemes)

    graphemes
    |> Enum.with_index()
    |> Enum.map(fn {char, idx} ->
      if idx > 0 and idx < len - 1 do
        prev = Enum.at(graphemes, idx - 1)
        next = Enum.at(graphemes, idx + 1)

        cond do
          char == "u" and String.contains?(@vowels, prev) and String.contains?(@vowels, next) -> "U"
          char == "y" and String.contains?(@vowels, prev) and String.contains?(@vowels, next) -> "Y"
          true -> char
        end
      else
        char
      end
    end)
    |> Enum.join()
  end

  # Calculate R1 and R2 (R1 must contain at least 3 letters)
  defp calculate_regions(word) do
    len = String.length(word)
    graphemes = String.graphemes(word)

    # Find R1 - first vowel followed by consonant
    r1_pos = Enum.reduce_while(1..(len - 1), len, fn i, _acc ->
      char_at_i = Enum.at(graphemes, i)
      char_at_prev = Enum.at(graphemes, i - 1)

      if char_at_i != nil and char_at_prev != nil and
         not String.contains?(@vowels, char_at_i) and
         String.contains?(@vowels, char_at_prev) do
        # Found vowel→consonant boundary at position i
        # R1 starts after this position (i+1)
        # But must ensure at least 3 letters before R1
        {:halt, max(i + 1, 3)}
      else
        {:cont, len}
      end
    end)

    r1 = if r1_pos < len, do: String.slice(word, r1_pos..-1//1), else: ""

    # Find R2 within R1
    r2 = if r1 != "" do
      r1_graphemes = String.graphemes(r1)
      r1_len = length(r1_graphemes)

      r2_offset = if r1_len > 1 do
        Enum.reduce_while(1..(r1_len - 1), r1_len, fn i, _acc ->
          char_at_i = Enum.at(r1_graphemes, i)
          char_at_prev = Enum.at(r1_graphemes, i - 1)

          if char_at_i != nil and char_at_prev != nil and
             not String.contains?(@vowels, char_at_i) and
             String.contains?(@vowels, char_at_prev) do
            {:halt, i + 1}
          else
            {:cont, r1_len}
          end
        end)
      else
        r1_len
      end

      if r2_offset < r1_len, do: String.slice(r1, r2_offset..-1//1), else: ""
    else
      ""
    end

    {r1, r2}
  end

  # Step 1: Standard suffix removal
  defp step1(word, r1, r2) do
    result = Enum.find_value(@step1_suffixes, fn suffix ->
      if String.ends_with?(r1, suffix) do
        cond do
          # Special case: s (must be preceded by valid s-ending)
          suffix == "s" ->
            if String.length(word) >= 2 and String.contains?(@s_ending, String.at(word, String.length(word) - 2)) do
              {
                String.slice(word, 0, String.length(word) - 1),
                String.slice(r1, 0, max(0, String.length(r1) - 1)),
                String.slice(r2, 0, max(0, String.length(r2) - 1))
              }
            else
              nil
            end

          # Standard removal (with special niss handling for en, es, e)
          true ->
            new_word = String.slice(word, 0, String.length(word) - String.length(suffix))
            new_r1 = String.slice(r1, 0, max(0, String.length(r1) - String.length(suffix)))
            new_r2 = String.slice(r2, 0, max(0, String.length(r2) - String.length(suffix)))

            # If suffix is en/es/e and preceded by niss, also remove final s from niss
            if suffix in ["en", "es", "e"] and String.ends_with?(new_word, "niss") do
              {
                String.slice(new_word, 0, String.length(new_word) - 1),
                String.slice(new_r1, 0, max(0, String.length(new_r1) - 1)),
                String.slice(new_r2, 0, max(0, String.length(new_r2) - 1))
              }
            else
              {new_word, new_r1, new_r2}
            end
        end
      end
    end)

    result || {word, r1, r2}
  end

  # Step 2: Additional suffix removal
  defp step2(word, r1, r2) do
    result = Enum.find_value(@step2_suffixes, fn suffix ->
      if String.ends_with?(r1, suffix) do
        cond do
          # Special case: st (must be preceded by valid st-ending and at least 3 letters)
          suffix == "st" ->
            if String.length(word) >= 5 and String.contains?(@st_ending, String.at(word, String.length(word) - 3)) do
              {
                String.slice(word, 0, String.length(word) - 2),
                String.slice(r1, 0, max(0, String.length(r1) - 2)),
                String.slice(r2, 0, max(0, String.length(r2) - 2))
              }
            else
              nil
            end

          # Standard removal
          true ->
            {
              String.slice(word, 0, String.length(word) - String.length(suffix)),
              String.slice(r1, 0, max(0, String.length(r1) - String.length(suffix))),
              String.slice(r2, 0, max(0, String.length(r2) - String.length(suffix)))
            }
        end
      end
    end)

    result || {word, r1, r2}
  end

  # Step 3: Derivational suffixes
  defp step3(word, r1, r2) do
    result = Enum.find_value(@step3_suffixes, fn suffix ->
      if String.ends_with?(r2, suffix) do
        len = String.length(word)
        suffix_len = String.length(suffix)

        cond do
          # end, ung: delete, and if preceded by ig (not by e), delete ig too
          suffix in ["end", "ung"] ->
            check_start = len - suffix_len - 2
            if check_start >= 0 and String.slice(word, check_start, 2) == "ig" do
              # Check if 'e' precedes 'ig'
              if check_start > 0 and String.at(word, check_start - 1) != "e" do
                # Check if 'ig' is in R2
                r2_check_pos = String.length(r2) - suffix_len - 2
                if r2_check_pos >= 0 and String.slice(r2, r2_check_pos, 2) == "ig" do
                  String.slice(word, 0, len - suffix_len - 2)
                else
                  String.slice(word, 0, len - suffix_len)
                end
              else
                String.slice(word, 0, len - suffix_len)
              end
            else
              String.slice(word, 0, len - suffix_len)
            end

          # ig, ik, isch: delete if not preceded by e
          suffix in ["ig", "ik", "isch"] ->
            check_pos = len - suffix_len - 1
            if check_pos >= 0 and String.at(word, check_pos) != "e" do
              String.slice(word, 0, len - suffix_len)
            else
              nil
            end

          # lich, heit: delete, and if preceded by er or en in R1, delete that too
          suffix in ["lich", "heit"] ->
            check_start = len - suffix_len - 2
            new_word = String.slice(word, 0, len - suffix_len)

            if check_start >= 0 do
              two_char = String.slice(word, check_start, 2)
              if two_char in ["er", "en"] do
                # Check if er/en is in R1
                r1_check_pos = String.length(r1) - suffix_len - 2
                if r1_check_pos >= 0 and String.slice(r1, r1_check_pos, 2) == two_char do
                  String.slice(word, 0, check_start)
                else
                  new_word
                end
              else
                new_word
              end
            else
              new_word
            end

          # keit: delete, and if preceded by lich or ig in R2, delete that too
          suffix == "keit" ->
            new_word = String.slice(word, 0, len - suffix_len)

            # Check for lich (4 chars)
            check_start_lich = len - suffix_len - 4
            if check_start_lich >= 0 and String.slice(word, check_start_lich, 4) == "lich" do
              r2_check_pos = String.length(r2) - suffix_len - 4
              if r2_check_pos >= 0 and String.slice(r2, r2_check_pos, 4) == "lich" do
                String.slice(word, 0, check_start_lich)
              else
                new_word
              end
            else
              # Check for ig (2 chars)
              check_start_ig = len - suffix_len - 2
              if check_start_ig >= 0 and String.slice(word, check_start_ig, 2) == "ig" do
                r2_check_pos = String.length(r2) - suffix_len - 2
                if r2_check_pos >= 0 and String.slice(r2, r2_check_pos, 2) == "ig" do
                  String.slice(word, 0, check_start_ig)
                else
                  new_word
                end
              else
                new_word
              end
            end

          true -> nil
        end
      end
    end)

    result || word
  end

  # Postlude: Remove umlauts and convert U/Y back to lowercase
  defp postlude(word) do
    word
    |> String.replace("ä", "a")
    |> String.replace("ö", "o")
    |> String.replace("ü", "u")
    |> String.replace("U", "u")
    |> String.replace("Y", "y")
  end
end
