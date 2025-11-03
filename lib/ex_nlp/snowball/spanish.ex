defmodule ExNlp.Snowball.Spanish do
  @moduledoc """
  Spanish stemming algorithm.

  Implementation of the Spanish Snowball stemmer following the algorithm
  described at http://snowballstem.org/algorithms/spanish/stemmer.html
  """

  @behaviour ExNlp.Snowball.Stemmer

  @vowels "aeiouáéíóúü"

  def vowels, do: @vowels

  @doc """
  Stems a Spanish word.

  ## Examples

      iex> ExNlp.Snowball.Spanish.stem("caminando")
      "camin"

      iex> ExNlp.Snowball.Spanish.stem("bonitas")
      "bonit"
  """
  def stem(word) when is_binary(word) do
    # Handle very short words
    if String.length(word) <= 2 do
      String.downcase(word)
    else
      word
      |> String.downcase()
      |> stem_impl()
    end
  end

  defp stem_impl(word) do
    r1_start = ExNlp.Snowball.Stemmer.r1(word, @vowels)
    r2_start = ExNlp.Snowball.Stemmer.r2(word, @vowels)
    rv_start = ExNlp.Snowball.Stemmer.rv_standard(word, @vowels)

    {word, _r1_start, _r2_start, rv_start, step1_success} =
      word
      |> step0(rv_start)
      |> step1(r1_start, r2_start, rv_start)

    if not step1_success do
      word
      |> step2a(rv_start)
      |> step2b(rv_start)
    else
      word
    end
    |> step3(rv_start)
    |> remove_accents()
  end

  # Step 0: Remove attached pronouns
  defp step0(word, rv_start) do
    pronouns = ["selas", "selos", "sela", "selo", "las", "les", "los", "nos", "me", "se", "la", "le", "lo"]

    Enum.reduce_while(pronouns, word, fn pronoun, acc ->
      if String.ends_with?(acc, pronoun) and String.length(acc) - String.length(pronoun) >= rv_start do
        stem = String.slice(acc, 0, String.length(acc) - String.length(pronoun))

        # Check if preceded by verb forms
        if String.ends_with?(stem, ["ando", "ándo", "ar", "ár", "er", "ér", "iendo", "iéndo", "ir", "ír"]) or
           (String.ends_with?(stem, "yendo") and String.ends_with?(acc, "uyendo" <> pronoun)) do
          {:halt, remove_accents(stem)}
        else
          {:cont, acc}
        end
      else
        {:cont, acc}
      end
    end)
  end

  # Step 1: Standard suffix removal
  defp step1(word, r1_start, r2_start, rv_start) do
    step1_suffixes = [
      "amientos", "imientos", "amiento", "imiento", "aciones", "uciones", "adoras", "adores",
      "ancias", "logías", "encias", "amente", "idades", "anzas", "ismos", "ables", "ibles",
      "istas", "adora", "ación", "antes", "ancia", "logía", "ución", "encia", "mente",
      "anza", "icos", "icas", "ismo", "able", "ible", "ista", "osos", "osas", "ador",
      "ante", "idad", "ivas", "ivos", "ico", "ica", "oso", "osa", "iva", "ivo"
    ]

    result = Enum.reduce_while(step1_suffixes, {word, false}, fn suffix, {acc, _success} ->
      cond do
        suffix == "amente" and String.ends_with?(acc, suffix) and String.length(acc) - 6 >= r1_start ->
          stem = String.slice(acc, 0..-7//-1)
          stem = handle_amente_suffix(stem, r2_start)
          {:halt, {stem, true}}

        String.ends_with?(acc, suffix) and String.length(acc) - String.length(suffix) >= r2_start ->
          stem = handle_step1_suffix(acc, suffix, r2_start)
          {:halt, {stem, true}}

        true ->
          {:cont, {acc, false}}
      end
    end)

    {new_word, step1_success} = result
    {new_word, r1_start, r2_start, rv_start, step1_success}
  end

  defp handle_amente_suffix(word, r2_start) do
    cond do
      String.ends_with?(word, "iv") and String.length(word) - 2 >= r2_start ->
        stem = String.slice(word, 0..-3//-1)
        if String.ends_with?(stem, "at") and String.length(stem) - 2 >= r2_start do
          String.slice(stem, 0..-3//-1)
        else
          stem
        end

      String.ends_with?(word, ["os", "ic", "ad"]) and String.length(word) - 2 >= r2_start ->
        String.slice(word, 0..-3//-1)

      true ->
        word
    end
  end

  defp handle_step1_suffix(word, suffix, r2_start) do
    stem = String.slice(word, 0, String.length(word) - String.length(suffix))

    cond do
      suffix in ["adora", "ador", "ación", "adoras", "adores", "aciones", "ante", "antes", "ancia", "ancias"] ->
        if String.ends_with?(stem, "ic") and String.length(stem) - 2 >= r2_start do
          String.slice(stem, 0..-3//-1)
        else
          stem
        end

      suffix in ["logía", "logías"] ->
        stem <> "log"

      suffix in ["ución", "uciones"] ->
        stem <> "u"

      suffix in ["encia", "encias"] ->
        stem <> "ente"

      suffix == "mente" ->
        if String.ends_with?(stem, ["ante", "able", "ible"]) and String.length(stem) - 4 >= r2_start do
          String.slice(stem, 0..-5//-1)
        else
          stem
        end

      suffix in ["idad", "idades"] ->
        new_stem = stem
        if String.ends_with?(new_stem, ["abil", "ic", "iv"]) do
          len = if String.ends_with?(new_stem, "abil"), do: 4, else: 2
          if String.length(new_stem) - len >= r2_start do
            String.slice(new_stem, 0, String.length(new_stem) - len)
          else
            new_stem
          end
        else
          new_stem
        end

      suffix in ["ivo", "iva", "ivos", "ivas"] ->
        if String.ends_with?(stem, "at") and String.length(stem) - 2 >= r2_start do
          String.slice(stem, 0..-3//-1)
        else
          stem
        end

      true ->
        stem
    end
  end

  # Step 2a: Verb suffixes beginning 'y'
  defp step2a(word, rv_start) do
    y_suffixes = ["yeron", "yendo", "yamos", "yais", "yan", "yen", "yas", "yes", "ya", "ye", "yo", "yó"]

    Enum.reduce_while(y_suffixes, word, fn suffix, acc ->
      if String.ends_with?(acc, suffix) and String.length(acc) - String.length(suffix) >= rv_start do
        # Check if preceded by 'u'
        stem = String.slice(acc, 0, String.length(acc) - String.length(suffix))
        if String.ends_with?(stem, "u") do
          {:halt, stem}
        else
          {:cont, acc}
        end
      else
        {:cont, acc}
      end
    end)
  end

  # Step 2b: Other verb suffixes
  defp step2b(word, rv_start) do
    verb_suffixes = [
      "aríamos", "eríamos", "iríamos", "iéramos", "iésemos", "aríais", "aremos", "eríais",
      "eremos", "iríais", "iremos", "ierais", "ieseis", "asteis", "isteis", "ábamos", "áramos",
      "ásemos", "arían", "arías", "aréis", "erían", "erías", "eréis", "irían", "irías", "iréis",
      "ieran", "iesen", "ieron", "iendo", "ieras", "ieses", "abais", "arais", "aseis", "éamos",
      "arán", "arás", "aría", "erán", "erás", "ería", "irán", "irás", "iría", "iera", "iese",
      "aste", "iste", "aban", "aran", "asen", "aron", "ando", "abas", "adas", "idas", "aras",
      "ases", "íais", "ados", "idos", "amos", "imos", "emos", "ará", "aré", "erá", "eré",
      "irá", "iré", "aba", "ada", "ida", "ara", "ase", "ían", "ado", "ido", "ías", "áis",
      "éis", "ía", "ad", "ed", "id", "an", "ió", "ar", "er", "ir", "as", "ís", "en", "es"
    ]

    Enum.reduce_while(verb_suffixes, word, fn suffix, acc ->
      if String.ends_with?(acc, suffix) and String.length(acc) - String.length(suffix) >= rv_start do
        stem = String.slice(acc, 0, String.length(acc) - String.length(suffix))

        # Special handling for "gu" before certain suffixes
        stem = if suffix in ["en", "es", "éis", "emos"] and String.ends_with?(stem, "gu") do
          String.slice(stem, 0..-2//-1) <> "g"
        else
          stem
        end

        {:halt, stem}
      else
        {:cont, acc}
      end
    end)
  end

  # Step 3: Residual suffix
  defp step3(word, rv_start) do
    suffixes = ["os", "a", "e", "o", "á", "é", "í", "ó"]

    Enum.reduce_while(suffixes, word, fn suffix, acc ->
      if String.ends_with?(acc, suffix) and String.length(acc) - String.length(suffix) >= rv_start do
        stem = String.slice(acc, 0, String.length(acc) - String.length(suffix))

        # Special handling for 'e' and 'é'
        stem = if suffix in ["e", "é"] and String.ends_with?(stem, "gu") and
                  String.length(stem) - 1 >= rv_start do
          String.slice(stem, 0..-2//-1) <> "g"
        else
          stem
        end

        {:halt, stem}
      else
        {:cont, acc}
      end
    end)
  end

  # Remove accents
  defp remove_accents(word) do
    word
    |> String.replace("á", "a")
    |> String.replace("é", "e")
    |> String.replace("í", "i")
    |> String.replace("ó", "o")
    |> String.replace("ú", "u")
  end
end
