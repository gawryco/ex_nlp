defmodule ExNlp.Snowball.French do
  @moduledoc """
  French stemming algorithm.

  Implementation of the French Snowball stemmer following the algorithm
  described at http://snowballstem.org/algorithms/french/stemmer.html
  """

  @behaviour ExNlp.Snowball.Stemmer

  @vowels "aeiouyâàëéêèïîôûù"

  def vowels, do: @vowels

  @doc """
  Stems a French word.

  ## Examples

      iex> ExNlp.Snowball.French.stem("contournement")
      "contourn"

      iex> ExNlp.Snowball.French.stem("continuellement")
      "continuel"
  """
  def stem(word) when is_binary(word) do
    word
    |> String.downcase()
    |> stem_impl()
  end

  defp stem_impl(word) do
    # Pre-process: mark special characters
    word = preprocess(word)

    r1_start = ExNlp.Snowball.Stemmer.r1(word, @vowels)
    r2_start = ExNlp.Snowball.Stemmer.r2(word, @vowels)
    rv_start = rv_french(word, @vowels)

    {word, step1_success, rv_ending_found} = step1(word, r1_start, r2_start, rv_start)

    {word, step2a_success} =
      if not step1_success or rv_ending_found do
        step2a(word, rv_start)
      else
        {word, false}
      end

    {word, step2b_success} =
      if not step2a_success and (not step1_success or rv_ending_found) do
        step2b(word, r2_start, rv_start)
      else
        {word, false}
      end

    word =
      if step1_success or step2a_success or step2b_success do
        step3(word)
      else
        step4(word, r2_start, rv_start)
      end

    word
    |> step5()
    |> step6()
    |> postprocess()
  end

  # Preprocess: Mark special characters
  defp preprocess(word) do
    chars = String.graphemes(word)
    length = length(chars)

    chars
    |> Enum.with_index()
    |> Enum.map(fn {char, i} ->
      cond do
        # Mark 'u' after 'q' as 'U'
        i > 0 and char == "u" and Enum.at(chars, i - 1) == "q" ->
          "U"

        # Mark 'u' between vowels as 'U'
        i > 0 and i < length - 1 and char == "u" and
            vowel?(Enum.at(chars, i - 1)) and vowel?(Enum.at(chars, i + 1)) ->
          "U"

        # Mark 'i' between vowels as 'I'
        i > 0 and i < length - 1 and char == "i" and
            vowel?(Enum.at(chars, i - 1)) and vowel?(Enum.at(chars, i + 1)) ->
          "I"

        # Mark 'y' preceded or followed by a vowel as 'Y'
        i > 0 and i < length - 1 and char == "y" and
            (vowel?(Enum.at(chars, i - 1)) or vowel?(Enum.at(chars, i + 1))) ->
          "Y"

        true ->
          char
      end
    end)
    |> Enum.join()
  end

  defp vowel?(char), do: char in ["a", "e", "i", "o", "u", "y", "â", "à", "ë", "é", "ê", "è", "ï", "î", "ô", "û", "ù"]

  # Step 1: Standard suffix removal
  defp step1(word, r1_start, r2_start, rv_start) do
    step1_suffixes = [
      "issements", "issement", "atrices", "atrice", "ateurs", "ations", "logies", "usions",
      "utions", "ements", "amment", "emment", "ances", "iqUes", "ismes", "ables", "istes",
      "ateur", "ation", "logie", "usion", "ution", "ences", "ement", "euses", "ments",
      "ance", "iqUe", "isme", "able", "iste", "ence", "ités", "ives", "eaux", "euse",
      "ment", "eux", "ité", "ive", "ifs", "aux", "if"
    ]

    result =
      Enum.reduce_while(step1_suffixes, {word, false, false}, fn suffix, {acc, _success, _rv_found} ->
        if String.ends_with?(acc, suffix) do
          {new_word, success, rv_found} = handle_step1_suffix(acc, suffix, r1_start, r2_start, rv_start)
          {:halt, {new_word, success, rv_found}}
        else
          {:cont, {acc, false, false}}
        end
      end)

    result
  end

  defp handle_step1_suffix(word, suffix, r1_start, r2_start, rv_start) do
    cond do
      suffix == "eaux" ->
        {String.slice(word, 0..-2//-1), true, false}

      suffix in ["euse", "euses"] and in_region?(word, r2_start, suffix) ->
        {String.slice(word, 0, String.length(word) - String.length(suffix)), true, false}

      suffix in ["euse", "euses"] and in_region?(word, r1_start, suffix) ->
        {String.replace_suffix(word, suffix, "eux"), true, false}

      suffix in ["ement", "ements"] and in_region?(word, rv_start, suffix) ->
        stem = String.slice(word, 0, String.length(word) - String.length(suffix))
        stem = handle_ement_suffix(stem, r2_start, rv_start)
        {stem, true, false}

      suffix == "amment" and in_region?(word, rv_start, suffix) ->
        {String.replace_suffix(word, "amment", "ant"), false, true}

      suffix == "emment" and in_region?(word, rv_start, suffix) ->
        {String.replace_suffix(word, "emment", "ent"), false, true}

      suffix in ["ment", "ments"] and in_region?(word, rv_start, suffix) ->
        rv_pos = String.length(word) - rv_start
        suffix_pos = String.length(word) - String.length(suffix)

        if suffix_pos > 0 and rv_pos > String.length(suffix) and
             vowel?(String.at(word, suffix_pos - 1)) do
          {String.slice(word, 0, String.length(word) - String.length(suffix)), false, true}
        else
          {word, false, false}
        end

      suffix == "aux" and in_region?(word, r1_start, suffix) ->
        {String.replace_suffix(word, "aux", "al"), true, false}

      suffix in ["issement", "issements"] and in_region?(word, r1_start, suffix) ->
        pos = String.length(word) - String.length(suffix) - 1
        if pos >= 0 and not vowel?(String.at(word, pos)) do
          {String.slice(word, 0, String.length(word) - String.length(suffix)), true, false}
        else
          {word, false, false}
        end

      suffix in ["ance", "iqUe", "isme", "able", "iste", "eux", "ances", "iqUes", "ismes", "ables", "istes"] and
          in_region?(word, r2_start, suffix) ->
        {String.slice(word, 0, String.length(word) - String.length(suffix)), true, false}

      suffix in ["atrice", "ateur", "ation", "atrices", "ateurs", "ations"] and
          in_region?(word, r2_start, suffix) ->
        stem = String.slice(word, 0, String.length(word) - String.length(suffix))
        stem = handle_ateur_suffix(stem, r2_start)
        {stem, true, false}

      suffix in ["logie", "logies"] and in_region?(word, r2_start, suffix) ->
        {String.replace_suffix(word, suffix, "log"), true, false}

      suffix in ["usion", "ution", "usions", "utions"] and in_region?(word, r2_start, suffix) ->
        {String.replace_suffix(word, suffix, "u"), true, false}

      suffix in ["ence", "ences"] and in_region?(word, r2_start, suffix) ->
        {String.replace_suffix(word, suffix, "ent"), true, false}

      suffix in ["ité", "ités"] and in_region?(word, r2_start, suffix) ->
        stem = String.slice(word, 0, String.length(word) - String.length(suffix))
        stem = handle_ite_suffix(stem, r2_start)
        {stem, true, false}

      suffix in ["if", "ive", "ifs", "ives"] and in_region?(word, r2_start, suffix) ->
        stem = String.slice(word, 0, String.length(word) - String.length(suffix))
        stem = handle_if_suffix(stem, r2_start)
        {stem, true, false}

      true ->
        {word, false, false}
    end
  end

  defp handle_ement_suffix(word, r2_start, rv_start) do
    r1_start = ExNlp.Snowball.Stemmer.r1(word, @vowels)

    cond do
      String.ends_with?(word, "iv") and in_region?(word, r2_start, "iv") ->
        stem = String.slice(word, 0..-3//-1)
        if String.ends_with?(stem, "at") and in_region?(stem, r2_start, "at") do
          String.slice(stem, 0..-3//-1)
        else
          stem
        end

      String.ends_with?(word, "eus") ->
        if in_region?(word, r2_start, "eus") do
          String.slice(word, 0..-4//-1)
        else
          if in_region?(word, r1_start, "eus") do
            String.replace_suffix(word, "eus", "eux")
          else
            word
          end
        end

      String.ends_with?(word, ["abl", "iqU"]) and
          (in_region?(word, r2_start, "abl") or in_region?(word, r2_start, "iqU")) ->
        String.slice(word, 0..-4//-1)

      String.ends_with?(word, ["ièr", "Ièr"]) and
          (in_region?(word, rv_start, "ièr") or in_region?(word, rv_start, "Ièr")) ->
        String.slice(word, 0..-4//-1) <> "i"

      true ->
        word
    end
  end

  defp handle_ateur_suffix(word, r2_start) do
    if String.ends_with?(word, "ic") do
      if in_region?(word, r2_start, "ic") do
        String.slice(word, 0..-3//-1)
      else
        String.replace_suffix(word, "ic", "iqU")
      end
    else
      word
    end
  end

  defp handle_ite_suffix(word, r2_start) do
    cond do
      String.ends_with?(word, "abil") ->
        if in_region?(word, r2_start, "abil") do
          String.slice(word, 0..-5//-1)
        else
          String.replace_suffix(word, "abil", "abl")
        end

      String.ends_with?(word, "ic") ->
        if in_region?(word, r2_start, "ic") do
          String.slice(word, 0..-3//-1)
        else
          String.replace_suffix(word, "ic", "iqU")
        end

      String.ends_with?(word, "iv") and in_region?(word, r2_start, "iv") ->
        String.slice(word, 0..-3//-1)

      true ->
        word
    end
  end

  defp handle_if_suffix(word, r2_start) do
    if String.ends_with?(word, "at") and in_region?(word, r2_start, "at") do
      stem = String.slice(word, 0..-3//-1)

      if String.ends_with?(stem, "ic") do
        if in_region?(stem, r2_start, "ic") do
          String.slice(stem, 0..-3//-1)
        else
          String.replace_suffix(stem, "ic", "iqU")
        end
      else
        stem
      end
    else
      word
    end
  end

  # Step 2a: Verb suffixes beginning with 'i'
  defp step2a(word, rv_start) do
    step2a_suffixes = [
      "issaIent", "issantes", "iraIent", "issante", "issants", "issions", "irions", "issais",
      "issait", "issant", "issent", "issiez", "issons", "irais", "irait", "irent", "iriez",
      "irons", "iront", "isses", "issez", "îmes", "îtes", "irai", "iras", "irez", "isse",
      "ies", "ira", "ît", "ie", "ir", "is", "it", "i"
    ]

    result =
      Enum.reduce_while(step2a_suffixes, {word, false}, fn suffix, {acc, _success} ->
        if String.ends_with?(acc, suffix) and in_region?(acc, rv_start, suffix) do
          rv_pos = String.length(acc) - rv_start
          suffix_pos = String.length(acc) - String.length(suffix)

          if rv_pos > String.length(suffix) and suffix_pos > 0 and
               not vowel?(String.at(acc, suffix_pos - 1)) do
            {:halt, {String.slice(acc, 0, String.length(acc) - String.length(suffix)), true}}
          else
            {:cont, {acc, false}}
          end
        else
          {:cont, {acc, false}}
        end
      end)

    result
  end

  # Step 2b: Other verb suffixes
  defp step2b(word, r2_start, rv_start) do
    step2b_suffixes = [
      "eraIent", "assions", "erions", "assent", "assiez", "èrent", "erais", "erait", "eriez",
      "erons", "eront", "aIent", "antes", "asses", "ions", "erai", "eras", "erez", "âmes",
      "âtes", "ante", "ants", "asse", "ées", "era", "iez", "ais", "ait", "ant", "ée", "és",
      "er", "ez", "ât", "ai", "as", "é", "a"
    ]

    result =
      Enum.reduce_while(step2b_suffixes, {word, false}, fn suffix, {acc, _success} ->
        if String.ends_with?(acc, suffix) and in_region?(acc, rv_start, suffix) do
          cond do
            suffix == "ions" and in_region?(acc, r2_start, "ions") ->
              {:halt, {String.slice(acc, 0..-5//-1), true}}

            suffix in ["eraIent", "erions", "èrent", "erais", "erait", "eriez", "erons", "eront",
                       "erai", "eras", "erez", "ées", "era", "iez", "ée", "és", "er", "ez", "é"] ->
              {:halt, {String.slice(acc, 0, String.length(acc) - String.length(suffix)), true}}

            suffix in ["assions", "assent", "assiez", "aIent", "antes", "asses", "âmes", "âtes",
                       "ante", "ants", "asse", "ais", "ait", "ant", "ât", "ai", "as", "a"] ->
              stem = String.slice(acc, 0, String.length(acc) - String.length(suffix))
              stem = if String.ends_with?(stem, "e"), do: String.slice(stem, 0..-2//-1), else: stem
              {:halt, {stem, true}}

            true ->
              {:cont, {acc, false}}
          end
        else
          {:cont, {acc, false}}
        end
      end)

    result
  end

  # Step 3: Replace final Y
  defp step3(word) do
    cond do
      String.ends_with?(word, "Y") ->
        String.replace_suffix(word, "Y", "i")

      String.ends_with?(word, "ç") ->
        String.replace_suffix(word, "ç", "c")

      true ->
        word
    end
  end

  # Step 4: Residual suffixes
  defp step4(word, r2_start, rv_start) do
    word =
      if String.length(word) >= 2 and String.ends_with?(word, "s") do
        char_before = String.at(word, -2)
        if char_before not in ["a", "i", "o", "u", "è", "s"] do
          String.slice(word, 0..-2//-1)
        else
          word
        end
      else
        word
      end

    step4_suffixes = ["ière", "Ière", "ion", "ier", "Ier", "e", "ë"]

    Enum.reduce_while(step4_suffixes, word, fn suffix, acc ->
      if String.ends_with?(acc, suffix) and in_region?(acc, rv_start, suffix) do
        result =
          cond do
            suffix == "ion" and in_region?(acc, r2_start, "ion") and String.length(acc) >= 4 ->
              char_before = String.at(acc, -4)
              if char_before in ["s", "t"] do
                String.slice(acc, 0..-4//-1)
              else
                acc
              end

            suffix in ["ier", "ière", "Ier", "Ière"] ->
              String.replace_suffix(acc, suffix, "i")

            suffix == "e" ->
              String.slice(acc, 0..-2//-1)

            suffix == "ë" and String.length(acc) >= 3 and String.slice(acc, -3..-2//-1) == "gu" ->
              String.slice(acc, 0..-2//-1)

            true ->
              acc
          end

        {:halt, result}
      else
        {:cont, acc}
      end
    end)
  end

  # Step 5: Undouble
  defp step5(word) do
    if String.ends_with?(word, ["enn", "onn", "ett", "ell", "eill"]) do
      String.slice(word, 0..-2//-1)
    else
      word
    end
  end

  # Step 6: Un-accent
  defp step6(word) do
    chars = String.graphemes(word)
    length = length(chars)

    # Find the last vowel
    last_vowel_pos =
      Enum.reduce((length - 1)..0, nil, fn i, acc ->
        if acc == nil do
          char = Enum.at(chars, i)
          if vowel?(char) do
            i
          else
            nil
          end
        else
          acc
        end
      end)

    if last_vowel_pos != nil and last_vowel_pos != length - 1 do
      char = Enum.at(chars, last_vowel_pos)

      if char in ["é", "è"] do
        List.replace_at(chars, last_vowel_pos, "e") |> Enum.join()
      else
        word
      end
    else
      word
    end
  end

  # Postprocess: Convert uppercase markers back
  defp postprocess(word) do
    word
    |> String.replace("I", "i")
    |> String.replace("U", "u")
    |> String.replace("Y", "y")
  end

  # French-specific RV region
  defp rv_french(word, _vowels) do
    chars = String.graphemes(word)
    length = length(chars)

    cond do
      length < 3 ->
        length

      # Special cases: par, col, tap at the beginning
      String.starts_with?(word, ["par", "col", "tap"]) ->
        3

      # If word begins with two vowels, RV is after third letter
      length >= 2 and vowel?(Enum.at(chars, 0)) and vowel?(Enum.at(chars, 1)) ->
        3

      # Otherwise, RV is after first vowel not at beginning
      true ->
        find_first_vowel_not_at_start(chars, 1)
    end
  end

  defp find_first_vowel_not_at_start(chars, pos) when pos < length(chars) do
    if vowel?(Enum.at(chars, pos)) do
      pos + 1
    else
      find_first_vowel_not_at_start(chars, pos + 1)
    end
  end

  defp find_first_vowel_not_at_start(chars, _pos), do: length(chars)

  defp in_region?(word, region_start, suffix) do
    suffix_pos = String.length(word) - String.length(suffix)
    suffix_pos >= region_start
  end
end
