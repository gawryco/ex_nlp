defmodule ExNlp.Snowball.English do
  @moduledoc """
  English Snowball stemmer (Porter2 algorithm).

  Optimized implementation with:
  - Binary pattern matching for suffix checks
  - Cached computations (lengths, graphemes, regions)
  - Reduced string allocations
  - More efficient character checking

  Based on the NLTK implementation and the official Snowball algorithm:
  http://snowball.tartarus.org/algorithms/english/stemmer.html
  """

  @behaviour ExNlp.Snowball.Stemmer

  @vowels "aeiouy"
  @vowels_charlist ~c"aeiouy"
  @double_consonants ["bb", "dd", "ff", "gg", "mm", "nn", "pp", "rr", "tt"]
  @li_ending_charlist ~c"cdeghkmnrt"

  @step0_suffixes ["'s'", "'s", "'"]
  @step1a_suffixes ["sses", "ied", "ies", "us", "ss", "s"]
  @step1b_suffixes ["eedly", "ingly", "edly", "eed", "ing", "ed"]
  @step2_suffixes [
    "ization", "ational", "fulness", "ousness", "iveness", "tional",
    "biliti", "lessli", "entli", "ation", "alism", "aliti", "ousli",
    "iviti", "fulli", "enci", "anci", "abli", "izer", "ator", "alli",
    "bli", "ogi", "li"
  ]
  @step3_suffixes [
    "ational", "tional", "alize", "icate", "iciti", "ative",
    "ical", "ness", "ful"
  ]
  @step4_suffixes [
    "ement", "ance", "ence", "able", "ible", "ment", "ant", "ent",
    "ism", "ate", "iti", "ous", "ive", "ize", "ion", "al", "er", "ic"
  ]

  @special_words %{
    "skis" => "ski",
    "skies" => "sky",
    "dying" => "die",
    "lying" => "lie",
    "tying" => "tie",
    "idly" => "idl",
    "gently" => "gentl",
    "ugly" => "ugli",
    "early" => "earli",
    "only" => "onli",
    "singly" => "singl",
    "sky" => "sky",
    "news" => "news",
    "howe" => "howe",
    "atlas" => "atlas",
    "cosmos" => "cosmos",
    "bias" => "bias",
    "andes" => "andes",
    "the" => "the",
    "inning" => "inning",
    "innings" => "inning",
    "outing" => "outing",
    "outings" => "outing",
    "canning" => "canning",
    "cannings" => "canning",
    "herring" => "herring",
    "herrings" => "herring",
    "earring" => "earring",
    "earrings" => "earring",
    "proceed" => "proceed",
    "proceeds" => "proceed",
    "proceeded" => "proceed",
    "proceeding" => "proceed",
    "exceed" => "exceed",
    "exceeds" => "exceed",
    "exceeded" => "exceed",
    "exceeding" => "exceed",
    "succeed" => "succeed",
    "succeeds" => "succeed",
    "succeeded" => "succeed",
    "succeeding" => "succeed"
  }

  @impl true
  def vowels, do: @vowels

  @impl true
  def stem(word) when is_binary(word) do
    word = String.downcase(word)

    # Check special words first
    case Map.get(@special_words, word) do
      nil ->
        word_len = byte_size(word)
        # Handle very short words (length <= 2)
        if word_len <= 2 do
          word
        else
          stem_impl(word, word_len)
        end
      special ->
        special
    end
  end

  # Main stemming implementation with cached word length
  defp stem_impl(word, _word_len) do
    # Normalize apostrophes (keep same order) - optimized to minimize allocations
    word = if String.contains?(word, "\u2019") or String.contains?(word, "\u2018") or String.contains?(word, "\u201B") do
      word
      |> String.replace("\u2019", "'")
      |> String.replace("\u2018", "'")
      |> String.replace("\u201B", "'")
    else
      word
    end

    # Remove leading apostrophe
    word = if String.starts_with?(word, "'") do
      :binary.part(word, 1, byte_size(word) - 1)
    else
      word
    end

    # Mark y as Y when it's a consonant
    word = mark_y_as_consonant(word)

    # Calculate R1 and R2 (cache positions)
    {r1_idx, r2_idx, r1_str, r2_str} = calculate_regions(word)

    # Apply stemming steps in exact order
    state = %{word: word, r1_idx: r1_idx, r2_idx: r2_idx, r1: r1_str, r2: r2_str}
    state = step0(state)
    state = step1a(state)
    state = step1b(state)
    state = step1c(state)
    state = step2(state)
    state = step3(state)
    state = step4(state)
    word = step5(state)

    # Convert Y back to y
    String.replace(word, "Y", "y")
  end

  # Optimized mark_y_as_consonant - single pass using reduce with charlist membership
  defp mark_y_as_consonant(word) do
    chars = String.to_charlist(word)
    vowels_chars = @vowels_charlist

    chars
    |> Enum.with_index()
    |> Enum.reduce([], fn {char, idx}, acc ->
      cond do
        # First character y -> Y
        idx == 0 and char == ?y -> [?Y | acc]
        # y after vowel -> Y (check previous char in charlist directly)
        idx > 0 and char == ?y ->
          prev_char = Enum.at(chars, idx - 1)
          if prev_char in vowels_chars do
            [?Y | acc]
          else
            [char | acc]
          end
        true -> [char | acc]
      end
    end)
    |> Enum.reverse()
    |> List.to_string()
  end

  # Calculate regions - return indices and strings for efficiency
  defp calculate_regions(word) do
    word_len = byte_size(word)

    # Special handling for certain prefixes
    cond do
      :binary.match(word, "gener") == {0, 5} or :binary.match(word, "arsen") == {0, 5} ->
        r1_idx = 5
        r1_str = :binary.part(word, 5, word_len - 5)
        r2_idx_pos = ExNlp.Snowball.Stemmer.r1(r1_str, @vowels)
        r2_idx = r1_idx + r2_idx_pos
        r2_str = if r2_idx_pos < byte_size(r1_str), do: :binary.part(r1_str, r2_idx_pos, byte_size(r1_str) - r2_idx_pos), else: ""
        {r1_idx, r2_idx, r1_str, r2_str}

      :binary.match(word, "commun") == {0, 6} ->
        r1_idx = 6
        r1_str = :binary.part(word, 6, word_len - 6)
        r2_idx_pos = ExNlp.Snowball.Stemmer.r1(r1_str, @vowels)
        r2_idx = r1_idx + r2_idx_pos
        r2_str = if r2_idx_pos < byte_size(r1_str), do: :binary.part(r1_str, r2_idx_pos, byte_size(r1_str) - r2_idx_pos), else: ""
        {r1_idx, r2_idx, r1_str, r2_str}

      true ->
        r1_idx = ExNlp.Snowball.Stemmer.r1(word, @vowels)
        r1_str = if r1_idx < word_len, do: :binary.part(word, r1_idx, word_len - r1_idx), else: ""
        r2_idx_pos = if r1_str != "", do: ExNlp.Snowball.Stemmer.r1(r1_str, @vowels), else: 0
        r2_idx = r1_idx + r2_idx_pos
        r2_str = if r2_idx_pos < byte_size(r1_str), do: :binary.part(r1_str, r2_idx_pos, byte_size(r1_str) - r2_idx_pos), else: ""
        {r1_idx, r2_idx, r1_str, r2_str}
    end
  end

  # Step 0: Remove apostrophe suffixes - using reduce_while for early termination
  defp step0(%{word: word, r1: r1, r2: r2} = state) do
    result = Enum.reduce_while(@step0_suffixes, nil, fn suffix, _acc ->
      suffix_len = byte_size(suffix)
      word_len = byte_size(word)
      if word_len >= suffix_len do
        case word do
          <<_base::binary-size(word_len - suffix_len), ^suffix::binary>> ->
            {:halt, {
              :binary.part(word, 0, word_len - suffix_len),
              :binary.part(r1, 0, max(0, byte_size(r1) - suffix_len)),
              :binary.part(r2, 0, max(0, byte_size(r2) - suffix_len))
            }}
          _ ->
            {:cont, nil}
        end
      else
        {:cont, nil}
      end
    end)

    case result do
      {new_word, new_r1, new_r2} ->
        %{state | word: new_word, r1: new_r1, r2: new_r2}
      nil ->
        state
    end
  end

  # Step 1a: Handle sses, ied/ies, s - optimized with reduce_while
  defp step1a(%{word: word, r1: r1, r2: r2} = state) do
    word_len = byte_size(word)

    result = Enum.reduce_while(@step1a_suffixes, nil, fn suffix, _acc ->
      suffix_len = byte_size(suffix)
      if word_len >= suffix_len and String.ends_with?(word, suffix) do
        result = case suffix do
          "sses" ->
            {:halt, {remove_suffix_bin(word, 2), remove_suffix_bin(r1, 2), remove_suffix_bin(r2, 2)}}

          s when s in ["ied", "ies"] ->
            base_len = word_len - suffix_len
            n = if base_len > 1, do: 2, else: 1
            {:halt, {remove_suffix_bin(word, n), remove_suffix_bin(r1, n), remove_suffix_bin(r2, n)}}

          "us" ->
            {:halt, {word, r1, r2}}

          "ss" ->
            {:halt, {word, r1, r2}}

          "s" ->
            base = :binary.part(word, 0, word_len - 1)
            if has_vowel_before_s?(base) do
              {:halt, {base, remove_suffix_bin(r1, 1), remove_suffix_bin(r2, 1)}}
            else
              {:cont, nil}
            end

          _ ->
            {:cont, nil}
        end
        result
      else
        {:cont, nil}
      end
    end)

    case result do
      {new_word, new_r1, new_r2} ->
        %{state | word: new_word, r1: new_r1, r2: new_r2}
      nil ->
        state
    end
  end

  # Optimized vowel check before 's'
  defp has_vowel_before_s?(word) do
    word_len = byte_size(word)
    if word_len < 2 do
      false
    else
      chars = String.to_charlist(:binary.part(word, 0, word_len))
      Enum.any?(chars, fn char -> char in @vowels_charlist end)
    end
  end

  # Step 1b: Handle ed/ing suffixes
  defp step1b(%{word: word, r1: r1, r2: r2} = state) do
    word_len = byte_size(word)

    result = Enum.reduce_while(@step1b_suffixes, nil, fn suffix, _acc ->
      suffix_len = byte_size(suffix)
      if word_len >= suffix_len and String.ends_with?(word, suffix) do
        result = case suffix do
          s when s in ["eed", "eedly"] ->
            r1_len = byte_size(r1)
            if r1_len >= suffix_len and String.ends_with?(r1, suffix) do
              new_word = String.replace_suffix(word, suffix, "ee")
              new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, suffix, "ee"), else: ""
              new_r2 = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, suffix, "ee"), else: ""
              {:halt, {new_word, new_r1, new_r2}}
            else
              {:halt, {word, r1, r2}}
            end

          _ ->
            stem = :binary.part(word, 0, word_len - suffix_len)
            if contains_vowel?(stem) do
              new_r1 = :binary.part(r1, 0, max(0, byte_size(r1) - suffix_len))
              new_r2 = :binary.part(r2, 0, max(0, byte_size(r2) - suffix_len))
              {new_word, new_r1, new_r2} = step1b_post(stem, new_r1, new_r2)
              {:halt, {new_word, new_r1, new_r2}}
            else
              {:cont, nil}
            end
        end
        result
      else
        {:cont, nil}
      end
    end)

    case result do
      {new_word, new_r1, new_r2} ->
        %{state | word: new_word, r1: new_r1, r2: new_r2}
      nil ->
        state
    end
  end

  # Step 1b post-processing
  defp step1b_post(word, r1, r2) do
    word_len = byte_size(word)

    cond do
      String.ends_with?(word, "at") or String.ends_with?(word, "bl") or String.ends_with?(word, "iz") ->
        r2_new = if word_len > 5 or byte_size(r1) >= 3, do: r2 <> "e", else: r2
        {word <> "e", r1 <> "e", r2_new}

      Enum.any?(@double_consonants, &String.ends_with?(word, &1)) ->
        {remove_suffix_bin(word, 1), remove_suffix_bin(r1, 1), remove_suffix_bin(r2, 1)}

      is_short_word?(word, r1) ->
        r1_new = if byte_size(r1) > 0, do: r1 <> "e", else: r1
        r2_new = if byte_size(r2) > 0, do: r2 <> "e", else: r2
        {word <> "e", r1_new, r2_new}

      true ->
        {word, r1, r2}
    end
  end

  # Optimized short word check
  defp is_short_word?(word, r1) do
    word_len = byte_size(word)
    cond do
      r1 == "" and word_len >= 3 ->
        chars = String.to_charlist(word)
        last = List.last(chars)
        second_last = Enum.at(chars, -2)
        third_last = Enum.at(chars, -3)

        not (last in @vowels_charlist) and
        not (last in ~c"wxY") and
        (second_last in @vowels_charlist) and
        not (third_last in @vowels_charlist)

      r1 == "" and word_len == 2 ->
        chars = String.to_charlist(word)
        first = List.first(chars)
        second = Enum.at(chars, 1)
        (first in @vowels_charlist) and not (second in @vowels_charlist)

      true -> false
    end
  end

  # Step 1c: Replace y/Y with i
  defp step1c(%{word: word, r1: r1, r2: r2} = state) do
    word_len = byte_size(word)
    if word_len > 2 and (String.ends_with?(word, "y") or String.ends_with?(word, "Y")) do
      base = :binary.part(word, 0, word_len - 1)
      chars = String.to_charlist(base)
      prev_char = List.last(chars)
      if not (prev_char in @vowels_charlist) do
        r1_len = byte_size(r1)
        r2_len = byte_size(r2)
        new_word = base <> "i"
        new_r1 = if r1_len >= 1, do: :binary.part(r1, 0, r1_len - 1) <> "i", else: ""
        new_r2 = if r2_len >= 1, do: :binary.part(r2, 0, r2_len - 1) <> "i", else: ""
        %{state | word: new_word, r1: new_r1, r2: new_r2}
      else
        state
      end
    else
      state
    end
  end

  # Step 2: Remove derivational suffixes - maintain exact order
  defp step2(%{word: word, r1: r1, r2: r2} = state) do
    result = Enum.reduce_while(@step2_suffixes, nil, fn suffix, _acc ->
      suffix_len = byte_size(suffix)
      word_len = byte_size(word)
      r1_len = byte_size(r1)

      if word_len >= suffix_len and r1_len >= suffix_len and String.ends_with?(word, suffix) and String.ends_with?(r1, suffix) do
        result = case suffix do
          "tional" ->
            {:halt, {remove_suffix_bin(word, 2), remove_suffix_bin(r1, 2), remove_suffix_bin(r2, 2)}}

          s when s in ["enci", "anci", "abli"] ->
            new_suffix = :binary.part(s, 0, suffix_len - 1) <> "e"
            new_word = String.replace_suffix(word, s, new_suffix)
            new_r1 = if r1_len >= 1, do: String.replace_suffix(r1, s, new_suffix), else: ""
            new_r2 = if byte_size(r2) >= 1, do: String.replace_suffix(r2, s, new_suffix), else: ""
            {:halt, {new_word, new_r1, new_r2}}

          "entli" ->
            {:halt, {remove_suffix_bin(word, 2), remove_suffix_bin(r1, 2), remove_suffix_bin(r2, 2)}}

          s when s in ["izer", "ization"] ->
            new_word = String.replace_suffix(word, s, "ize")
            new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, s, "ize"), else: ""
            new_r2 = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, s, "ize"), else: ""
            {:halt, {new_word, new_r1, new_r2}}

          s when s in ["ational", "ation", "ator"] ->
            new_word = String.replace_suffix(word, s, "ate")
            new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, s, "ate"), else: ""
            new_r2_val = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, s, "ate"), else: "e"
            {:halt, {new_word, new_r1, new_r2_val}}

          s when s in ["alism", "aliti", "alli"] ->
            new_word = String.replace_suffix(word, s, "al")
            new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, s, "al"), else: ""
            new_r2 = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, s, "al"), else: ""
            {:halt, {new_word, new_r1, new_r2}}

          "fulness" ->
            {:halt, {remove_suffix_bin(word, 4), remove_suffix_bin(r1, 4), remove_suffix_bin(r2, 4)}}

          s when s in ["ousli", "ousness"] ->
            new_word = String.replace_suffix(word, s, "ous")
            new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, s, "ous"), else: ""
            new_r2 = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, s, "ous"), else: ""
            {:halt, {new_word, new_r1, new_r2}}

          s when s in ["iveness", "iviti"] ->
            new_word = String.replace_suffix(word, s, "ive")
            new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, s, "ive"), else: ""
            new_r2_val = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, s, "ive"), else: "e"
            {:halt, {new_word, new_r1, new_r2_val}}

          s when s in ["biliti", "bli"] ->
            new_word = String.replace_suffix(word, s, "ble")
            new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, s, "ble"), else: ""
            new_r2 = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, s, "ble"), else: ""
            {:halt, {new_word, new_r1, new_r2}}

          "ogi" ->
            if word_len >= 4 and String.at(word, word_len - 4) == "l" do
              {:halt, {remove_suffix_bin(word, 1), remove_suffix_bin(r1, 1), remove_suffix_bin(r2, 1)}}
            else
              {:cont, nil}
            end

          s when s in ["fulli", "lessli"] ->
            {:halt, {remove_suffix_bin(word, 2), remove_suffix_bin(r1, 2), remove_suffix_bin(r2, 2)}}

          "li" ->
            if word_len >= 3 do
              char_at_pos = String.to_charlist(word) |> Enum.at(word_len - 3)
              if char_at_pos in @li_ending_charlist do
                {:halt, {remove_suffix_bin(word, 2), remove_suffix_bin(r1, 2), remove_suffix_bin(r2, 2)}}
              else
                {:cont, nil}
              end
            else
              {:cont, nil}
            end

          _ ->
            {:cont, nil}
        end
        result
      else
        {:cont, nil}
      end
    end)

    case result do
      {new_word, new_r1, new_r2} ->
        %{state | word: new_word, r1: new_r1, r2: new_r2}
      nil ->
        state
    end
  end

  # Step 3: Remove derivational suffixes
  defp step3(%{word: word, r1: r1, r2: r2} = state) do
    result = Enum.reduce_while(@step3_suffixes, nil, fn suffix, _acc ->
      suffix_len = byte_size(suffix)
      word_len = byte_size(word)
      r1_len = byte_size(r1)

      if word_len >= suffix_len and r1_len >= suffix_len and String.ends_with?(word, suffix) and String.ends_with?(r1, suffix) do
        result = case suffix do
          "tional" ->
            {:halt, {remove_suffix_bin(word, 2), remove_suffix_bin(r1, 2), remove_suffix_bin(r2, 2)}}

          "ational" ->
            new_word = String.replace_suffix(word, suffix, "ate")
            new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, suffix, "ate"), else: ""
            new_r2 = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, suffix, "ate"), else: ""
            {:halt, {new_word, new_r1, new_r2}}

          "alize" ->
            {:halt, {remove_suffix_bin(word, 3), remove_suffix_bin(r1, 3), remove_suffix_bin(r2, 3)}}

          s when s in ["icate", "iciti", "ical"] ->
            new_word = String.replace_suffix(word, s, "ic")
            new_r1 = if r1_len >= suffix_len, do: String.replace_suffix(r1, s, "ic"), else: ""
            new_r2 = if byte_size(r2) >= suffix_len, do: String.replace_suffix(r2, s, "ic"), else: ""
            {:halt, {new_word, new_r1, new_r2}}

          s when s in ["ful", "ness"] ->
            {:halt, {remove_suffix_bin(word, suffix_len), remove_suffix_bin(r1, suffix_len), remove_suffix_bin(r2, suffix_len)}}

          "ative" ->
            if String.ends_with?(r2, suffix) do
              {:halt, {remove_suffix_bin(word, 5), remove_suffix_bin(r1, 5), remove_suffix_bin(r2, 5)}}
            else
              {:cont, nil}
            end

          _ ->
            {:cont, nil}
        end
        result
      else
        {:cont, nil}
      end
    end)

    case result do
      {new_word, new_r1, new_r2} ->
        %{state | word: new_word, r1: new_r1, r2: new_r2}
      nil ->
        state
    end
  end

  # Step 4: Remove derivational suffixes in R2
  defp step4(%{word: word, r1: r1, r2: r2} = state) do
    result = Enum.reduce_while(@step4_suffixes, nil, fn suffix, _acc ->
      suffix_len = byte_size(suffix)
      word_len = byte_size(word)
      r2_len = byte_size(r2)

      if word_len >= suffix_len and r2_len >= suffix_len and String.ends_with?(word, suffix) and String.ends_with?(r2, suffix) do
        result = case suffix do
          "ion" ->
            if word_len >= 4 do
              char_at_pos = String.to_charlist(word) |> Enum.at(word_len - 4)
              if char_at_pos in ~c"st" do
                {:halt, {remove_suffix_bin(word, 3), remove_suffix_bin(r1, 3), remove_suffix_bin(r2, 3)}}
              else
                {:cont, nil}
              end
            else
              {:cont, nil}
            end

          _ ->
            {:halt, {remove_suffix_bin(word, suffix_len), remove_suffix_bin(r1, suffix_len), remove_suffix_bin(r2, suffix_len)}}
        end
        result
      else
        {:cont, nil}
      end
    end)

    case result do
      {new_word, new_r1, new_r2} ->
        %{state | word: new_word, r1: new_r1, r2: new_r2}
      nil ->
        state
    end
  end

  # Step 5: Remove final e or l
  defp step5(%{word: word, r1: r1, r2: r2}) do
    word_len = byte_size(word)

    cond do
      # Step 5a: Remove e from R2
      byte_size(r2) >= 1 and String.ends_with?(r2, "e") ->
        :binary.part(word, 0, word_len - 1)

      # Step 5a: Remove e from R1 with conditions
      byte_size(r1) >= 1 and String.ends_with?(r1, "e") and word_len >= 4 ->
        chars = String.to_charlist(word)
        second_last = Enum.at(chars, -2)
        third_last = Enum.at(chars, -3)
        fourth_last = Enum.at(chars, -4)

        if (second_last in @vowels_charlist) or
           (second_last in ~c"wxY") or
           not (third_last in @vowels_charlist) or
           (fourth_last in @vowels_charlist) do
          :binary.part(word, 0, word_len - 1)
        else
          word
        end

      # Step 5b: Remove double l from R2
      byte_size(r2) >= 1 and String.ends_with?(r2, "l") and word_len >= 2 and String.at(word, word_len - 2) == "l" ->
        :binary.part(word, 0, word_len - 1)

      true ->
        word
    end
  end

  # Helper functions with binary operations
  defp remove_suffix_bin(str, n) when is_binary(str) do
    len = byte_size(str)
    if len > n, do: :binary.part(str, 0, len - n), else: ""
  end

  defp contains_vowel?(str) do
    chars = String.to_charlist(str)
    Enum.any?(chars, fn char -> char in @vowels_charlist end)
  end
end
