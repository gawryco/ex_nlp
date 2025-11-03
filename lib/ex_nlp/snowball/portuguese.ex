defmodule ExNlp.Snowball.Portuguese do
  @moduledoc """
  Portuguese stemming algorithm.

  Optimized implementation with minimal optimizations (Unicode-safe):
  - Cached string length computations to avoid redundant calls
  - Reduced duplicate String.length calls within functions

  Note: Uses String.length/String.slice instead of byte_size/:binary.part
  to properly handle Unicode characters like ã, õ, ç, á, é, í, ó, ú, â, ê, ô.

  Strategy: Keep original structure, only cache repeated computations.
  """

  @behaviour ExNlp.Snowball.Stemmer

  @vowels "aeiouáéíóúâêô"

  @step1_suffixes [
    "amentos", "imentos", "uço~es", "amento", "imento", "adoras", "adores",
    "aço~es", "logias", "ências", "amente", "idades", "anças", "ismos",
    "istas", "adora", "aça~o", "antes", "ância", "logia", "uça~o",
    "ência", "mente", "idade", "ança", "ezas", "icos", "icas", "ismo",
    "ável", "ível", "ista", "osos", "osas", "ador", "ante", "ivas",
    "ivos", "iras", "eza", "ico", "ica", "oso", "osa", "iva", "ivo", "ira"
  ]

  @step2_suffixes [
    "aríamos", "eríamos", "iríamos", "ássemos", "êssemos", "íssemos",
    "aríeis", "eríeis", "iríeis", "ásseis", "ésseis", "ísseis",
    "áramos", "éramos", "íramos", "ávamos", "aremos", "eremos",
    "iremos", "ariam", "eriam", "iriam", "assem", "essem", "issem",
    "ara~o", "era~o", "ira~o", "arias", "erias", "irias", "ardes",
    "erdes", "irdes", "asses", "esses", "isses", "astes", "estes",
    "istes", "áreis", "areis", "éreis", "ereis", "íreis", "ireis",
    "áveis", "íamos", "armos", "ermos", "irmos", "aria", "eria",
    "iria", "asse", "esse", "isse", "aste", "este", "iste", "arei",
    "erei", "irei", "aram", "eram", "iram", "avam", "arem", "erem",
    "irem", "ando", "endo", "indo", "adas", "idas", "arás", "aras",
    "erás", "eras", "irás", "avas", "ares", "eres", "ires", "íeis",
    "ados", "idos", "ámos", "amos", "emos", "imos", "iras", "ada",
    "ida", "ará", "ara", "erá", "era", "irá", "ava", "iam", "ado",
    "ido", "ias", "ais", "eis", "ira", "ia", "ei", "am", "em",
    "ar", "er", "ir", "as", "es", "is", "eu", "iu", "ou"
  ]

  @step4_suffixes ["os", "a", "i", "o", "á", "í", "ó"]

  def vowels, do: @vowels

  @doc """
  Stems a Portuguese word.

  ## Examples

      iex> ExNlp.Snowball.Portuguese.stem("bonita")
      "bonit"

      iex> ExNlp.Snowball.Portuguese.stem("corrência")
      "corr"
  """
  def stem(word) when is_binary(word) do
    word = String.downcase(word)
    word_len = String.length(word)

    # Handle very short words
    if word_len <= 2 do
      word
    else
      # Preprocessing
      word = word
      |> String.replace("ã", "a~")
      |> String.replace("õ", "o~")
      |> String.replace("qü", "qu")
      |> String.replace("gü", "gu")

      # Calculate regions - cache word_len
      word_len = String.length(word)
      r1_pos = ExNlp.Snowball.Stemmer.r1(word, @vowels)
      r1 = if r1_pos < word_len, do: String.slice(word, r1_pos..-1//1), else: ""

      r2_pos = if r1 != "", do: r1_pos + ExNlp.Snowball.Stemmer.r1(r1, @vowels), else: word_len
      r2 = if r2_pos < word_len, do: String.slice(word, r2_pos..-1//1), else: ""

      rv_pos = ExNlp.Snowball.Stemmer.rv_standard(word, @vowels)
      rv = if rv_pos < word_len, do: String.slice(word, rv_pos..-1//1), else: ""

      # Apply steps in exact order
      {word, _r2, rv, step1_success} = step1(word, r2, rv)
      {word, rv, step2_success} = step2(word, rv, step1_success)
      {word, rv} = step3(word, rv, step1_success, step2_success)
      {word, rv} = step4(word, rv, step1_success, step2_success)
      word = step5(word, rv)

      # Postprocessing
      word
      |> String.replace("a~", "ã")
      |> String.replace("o~", "õ")
    end
  end

  # Step 1: Standard suffix removal - minimal optimization: cache lengths
  defp step1(word, r2, rv) do
    result = Enum.find_value(@step1_suffixes, fn suffix ->
      if String.ends_with?(word, suffix) do
        # Cache suffix length once
        suffix_len = String.length(suffix)
        result = cond do
          # Special case: amente
          suffix == "amente" and String.ends_with?(r1_from_word(word), suffix) ->
            word_len = String.length(word)
            new_word = String.slice(word, 0, word_len - 6)
            r2_len = String.length(r2)
            new_r2 = String.slice(r2, 0, max(0, r2_len - 6))
            rv_len = String.length(rv)
            new_rv = String.slice(rv, 0, max(0, rv_len - 6))

            {new_word, new_r2, new_rv} = cond do
              String.ends_with?(new_r2, "iv") ->
                new_word_len = String.length(new_word)
                new_word = String.slice(new_word, 0, new_word_len - 2)
                new_r2_len = String.length(new_r2)
                new_r2 = String.slice(new_r2, 0, max(0, new_r2_len - 2))
                new_rv_len = String.length(new_rv)
                new_rv = String.slice(new_rv, 0, max(0, new_rv_len - 2))

                if String.ends_with?(new_r2, "at") do
                  new_word_len = String.length(new_word)
                  {
                    String.slice(new_word, 0, new_word_len - 2),
                    String.slice(new_r2, 0, max(0, String.length(new_r2) - 2)),
                    String.slice(new_rv, 0, max(0, String.length(new_rv) - 2))
                  }
                else
                  {new_word, new_r2, new_rv}
                end

              String.ends_with?(new_r2, "os") or String.ends_with?(new_r2, "ic") or String.ends_with?(new_r2, "ad") ->
                word_len = String.length(new_word)
                r2_len = String.length(new_r2)
                rv_len = String.length(new_rv)
                {
                  String.slice(new_word, 0, word_len - 2),
                  String.slice(new_r2, 0, max(0, r2_len - 2)),
                  String.slice(new_rv, 0, max(0, rv_len - 2))
                }

              true -> {new_word, new_r2, new_rv}
            end

            {new_word, new_r2, new_rv, true}

          # Special case: ira/iras preceded by 'e'
          suffix in ["ira", "iras"] and String.ends_with?(rv, suffix) ->
            word_len = String.length(word)
            if word_len > suffix_len and String.at(word, word_len - suffix_len - 1) == "e" do
              {
                String.replace_suffix(word, suffix, "ir"),
                r2,
                String.replace_suffix(rv, suffix, "ir"),
                true
              }
            else
              nil
            end

          # Standard R2 check
          String.ends_with?(r2, suffix) ->
            word_len = String.length(word)
            new_word = cond do
              suffix in ["logia", "logias"] ->
                String.replace_suffix(word, suffix, "log")

              suffix in ["uça~o", "uço~es"] ->
                String.replace_suffix(word, suffix, "u")

              suffix in ["ência", "ências"] ->
                String.replace_suffix(word, suffix, "ente")

              suffix == "mente" ->
                stem = String.slice(word, 0, word_len - 5)
                r2_len = String.length(r2)
                new_r2 = String.slice(r2, 0, max(0, r2_len - 5))

                if String.ends_with?(new_r2, "ante") or String.ends_with?(new_r2, "avel") or String.ends_with?(new_r2, "ivel") do
                  stem_len = String.length(stem)
                  String.slice(stem, 0, stem_len - 4)
                else
                  stem
                end

              suffix in ["idade", "idades"] ->
                stem = String.slice(word, 0, word_len - suffix_len)
                r2_len = String.length(r2)
                new_r2 = String.slice(r2, 0, max(0, r2_len - suffix_len))

                cond do
                  String.ends_with?(new_r2, "ic") or String.ends_with?(new_r2, "iv") ->
                    stem_len = String.length(stem)
                    String.slice(stem, 0, stem_len - 2)

                  String.ends_with?(new_r2, "abil") ->
                    stem_len = String.length(stem)
                    String.slice(stem, 0, stem_len - 4)

                  true -> stem
                end

              suffix in ["iva", "ivo", "ivas", "ivos"] ->
                stem = String.slice(word, 0, word_len - suffix_len)
                r2_len = String.length(r2)
                new_r2 = String.slice(r2, 0, max(0, r2_len - suffix_len))

                if String.ends_with?(new_r2, "at") do
                  stem_len = String.length(stem)
                  String.slice(stem, 0, stem_len - 2)
                else
                  stem
                end

              true ->
                String.slice(word, 0, word_len - suffix_len)
            end

            rv_len = String.length(rv)
            new_rv = String.slice(rv, 0, max(0, rv_len - suffix_len))
            {new_word, r2, new_rv, true}

          true -> nil
        end
        result
      end
    end)

    result || {word, r2, rv, false}
  end

  # Step 2: Verb suffixes - keep original structure
  defp step2(word, rv, step1_success) do
    if step1_success do
      {word, rv, false}
    else
      result = Enum.find_value(@step2_suffixes, fn suffix ->
        if String.ends_with?(rv, suffix) do
          suffix_len = String.length(suffix)
          word_len = String.length(word)
          {
            String.slice(word, 0, word_len - suffix_len),
            String.slice(rv, 0, max(0, String.length(rv) - suffix_len)),
            true
          }
        end
      end)

      result || {word, rv, false}
    end
  end

  # Step 3: Delete 'i' after 'c'
  defp step3(word, rv, step1_success, step2_success) do
    if (step1_success or step2_success) and String.ends_with?(rv, "i") do
      word_len = String.length(word)
      if word_len >= 2 and String.at(word, word_len - 2) == "c" do
        {String.slice(word, 0, word_len - 1), String.slice(rv, 0, max(0, String.length(rv) - 1))}
      else
        {word, rv}
      end
    else
      {word, rv}
    end
  end

  # Step 4: Residual suffix
  defp step4(word, rv, step1_success, step2_success) do
    if not step1_success and not step2_success do
      result = Enum.find_value(@step4_suffixes, fn suffix ->
        if String.ends_with?(rv, suffix) do
          suffix_len = String.length(suffix)
          word_len = String.length(word)
          {
            String.slice(word, 0, word_len - suffix_len),
            String.slice(rv, 0, max(0, String.length(rv) - suffix_len))
          }
        end
      end)

      result || {word, rv}
    else
      {word, rv}
    end
  end

  # Step 5: Final cleanup
  defp step5(word, rv) do
    rv_len = String.length(rv)
    cond do
      rv_len >= 1 and (String.ends_with?(rv, "e") or String.ends_with?(rv, "é") or String.ends_with?(rv, "ê")) ->
        word_len = String.length(word)
        new_word = String.slice(word, 0, word_len - 1)
        new_rv = String.slice(rv, 0, rv_len - 1)

        if (String.ends_with?(new_word, "gu") and String.ends_with?(new_rv, "u")) or
           (String.ends_with?(new_word, "ci") and String.ends_with?(new_rv, "i")) do
          new_word_len = String.length(new_word)
          String.slice(new_word, 0, new_word_len - 1)
        else
          new_word
        end

      String.ends_with?(word, "ç") ->
        String.replace_suffix(word, "ç", "c")

      true -> word
    end
  end

  # Helper to get R1 from word
  defp r1_from_word(word) do
    r1_pos = ExNlp.Snowball.Stemmer.r1(word, @vowels)
    word_len = String.length(word)
    if r1_pos < word_len, do: String.slice(word, r1_pos..-1//1), else: ""
  end
end
