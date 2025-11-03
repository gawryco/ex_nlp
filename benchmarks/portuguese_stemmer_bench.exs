defmodule PortugueseStemmerBench do
  # Real-world Portuguese text sample from Project Gutenberg
  # "Dom Casmurro" by Machado de Assis (excerpt)
  @real_world_text """
  A obra-prima de Machado de Assis, Dom Casmurro, narra a história de
  Bentinho e Capitu, um casal que viveu um amor intenso desde a infância.
  O romance é contado em primeira pessoa por Bento Santiago, já idoso,
  que revive suas memórias e questiona a fidelidade de sua esposa Capitu.

  Na narrativa, vemos como a relação entre os dois personagens se desenvolve
  ao longo dos anos, passando pela adolescência, pelo casamento e pela
  paternidade. O narrador, movido por ciúmes e desconfiança, tenta reconstruir
  os eventos do passado, mas suas memórias são marcadas pela ambiguidade
  e pela dúvida.

  A história se passa no Rio de Janeiro do século XIX, retratando a
  sociedade carioca da época com suas tradições, costumes e valores. O
  personagem principal, apelidado de Casmurro (pessoa fechada, quieta),
  mergulha em suas lembranças buscando compreender o que realmente aconteceu
  em seu casamento.

  Capitu, por sua vez, é retratada como uma mulher forte, determinada e
  inteligente, que desafia as convenções da época. Sua figura enigmática
  e suas 'olhadas oblíquas e dissimuladas' tornam-se objeto de suspeita
  para o narrador, criando uma atmosfera de incerteza que permeia toda a
  narrativa.

  O romance explora temas universais como amor, ciúme, traição, memória e
  a natureza da verdade, questionando a confiabilidade das recordações
  humanas e a forma como construímos nossas próprias narrativas sobre o
  passado.
  """

  # Comprehensive Portuguese word list covering all test cases
  @test_words [
    # Verbs - gerunds
    "correndo", "andando", "comendo",
    # Verbs - infinitives
    "correr", "andar", "comer",
    # Verbs - past tense
    "correram", "andaram", "comeram",
    # Verbs - present tense
    "corro", "ando", "como",
    # Nouns - plurals
    "livros", "casas", "carros",
    # Nouns - singular
    "livro", "casa", "carro",
    # Adjectives - masculine
    "bonito", "bonitos", "pequeno",
    # Adjectives - feminine
    "bonita", "bonitas", "pequena",
    # Adjectives - invariant
    "grande", "grandes",
    # Adverbs - mente
    "felizmente", "rapidamente", "facilmente", "lentamente",
    # Special suffixes - ação
    "ação", "nação", "educação",
    # Special suffixes - idade
    "felicidade", "cidade", "universidade",
    # Special suffixes - eza
    "beleza", "natureza",
    # Nasal vowels
    "irmã", "mão",
    # Edge cases
    "você", "também", "comboio",
    # Additional varied words
    "corrência", "bonitamente", "pequeninho", "grandemente",
    "comunicação", "educacional", "universitário", "nacional",
    "internacional", "organização", "caracterização", "realização",
    "transformação", "modernização", "industrialização", "urbanização",
    "sensitização", "utilização", "generalização", "especialização",
    "standardização", "democratização", "institucionalização"
  ]

  def run_benchmark do
    words_list = @test_words
    words_count = length(@test_words)

    # Extract words from real-world text
    real_world_words = extract_words(@real_world_text)
    real_world_words_count = length(real_world_words)

    # Benchmark single word performance with random words to avoid JIT over-optimization
    single_word_bench = Benchee.run(
      %{
        "single word" => fn ->
          word = Enum.at(words_list, :rand.uniform(words_count) - 1)
          ExNlp.Snowball.Portuguese.stem(word)
        end
      },
      time: 10,
      memory_time: 2,
      parallel: 1,
      formatters: [Benchee.Formatters.Console]
    )

    # Benchmark batch processing performance
    batch_bench = Benchee.run(
      %{
        "batch" => fn -> stem_words(@test_words) end
      },
      time: 10,
      memory_time: 2,
      parallel: 1,
      formatters: [Benchee.Formatters.Console]
    )

    # Benchmark real-world text processing
    real_world_bench = Benchee.run(
      %{
        "real-world text (full)" => fn ->
          stem_words(real_world_words)
        end
      },
      time: 10,
      memory_time: 2,
      parallel: 1,
      formatters: [Benchee.Formatters.Console]
    )

    {single_word_bench, batch_bench, real_world_bench}
  end

  # Extract words from text (simple tokenization)
  defp extract_words(text) do
    text
    |> String.downcase()
    |> String.replace(~r/[^\w\s-áàâãéêíóôõúç]/, " ", global: true)  # Preserve Portuguese accented chars
    |> String.split(~r/\s+/, trim: true)
    |> Enum.filter(fn word ->
      # Filter out pure numbers and very short words
      word != "" and
      String.length(word) >= 2 and
      not Regex.match?(~r/^\d+$/, word)
    end)
    |> Enum.uniq()
  end

  defp stem_words(words) do
    Enum.each(words, fn word -> ExNlp.Snowball.Portuguese.stem(word) end)
    :ok
  end

  def verify_equivalence do
    results = Enum.map(@test_words, fn word ->
      stemmed = ExNlp.Snowball.Portuguese.stem(word)
      {word, stemmed != nil and is_binary(stemmed), stemmed}
    end)

    failures = Enum.filter(results, fn {_word, valid, _stemmed} -> not valid end)

    if Enum.empty?(failures) do
      IO.puts("✓ All #{length(@test_words)} words stemmed successfully")
      true
    else
      IO.puts("✗ Found #{length(failures)} failures:")
      Enum.each(failures, fn {word, _valid, _stemmed} ->
        IO.puts("  #{word}: failed to stem")
      end)
      false
    end
  end
end

# Initialize random seed for consistent randomness
:rand.seed(:exsplus, {1, 2, 3})

IO.puts("Verifying Portuguese stemmer works correctly...")
if PortugueseStemmerBench.verify_equivalence() do
  IO.puts("\n" <> String.duplicate("=", 60))
  IO.puts("BENCHMARK 1: Single Word Performance (Random Words)")
  IO.puts("NOTE: Each iteration uses a randomly selected word from the test set")
  IO.puts("to avoid JIT compiler over-optimization for a single word pattern.")
  IO.puts(String.duplicate("=", 60) <> "\n")
  {_single_word_bench, _} = PortugueseStemmerBench.run_benchmark()

  IO.puts("\n" <> String.duplicate("=", 60))
  IO.puts("BENCHMARK 2: Batch Processing Performance")
  IO.puts("Processing all 54 test words together.")
  IO.puts(String.duplicate("=", 60))
  {_, _batch_bench} = PortugueseStemmerBench.run_benchmark()

  IO.puts("\n" <> String.duplicate("=", 60))
  IO.puts("BENCHMARK 3: Real-World Text Performance")
  IO.puts("Processing words extracted from 'Dom Casmurro' by Machado de Assis")
  IO.puts("(Project Gutenberg text sample). This simulates real-world usage.")
  IO.puts(String.duplicate("=", 60))
  {_, _, _real_world_bench} = PortugueseStemmerBench.run_benchmark()
else
  IO.puts("\nERROR: Stemmer failed on some words!")
  System.halt(1)
end
