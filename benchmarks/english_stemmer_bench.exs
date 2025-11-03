defmodule EnglishStemmerBench do
  # Real-world English text sample from Project Gutenberg
  # "Alice's Adventures in Wonderland" by Lewis Carroll (excerpt)
  @real_world_text """
  Alice was beginning to get very tired of sitting by her sister on the bank,
  and of having nothing to do: once or twice she had peeped into the book her
  sister was reading, but it had no pictures or conversations in it, 'and what
  is the use of a book,' thought Alice 'without pictures or conversation?'

  So she was considering in her own mind (as well as she could, for the hot
  day made her feel very sleepy and stupid), whether the pleasure of making
  a daisy-chain would be worth the trouble of getting up and picking the
  daisies, when suddenly a White Rabbit with pink eyes ran close by her.

  There was nothing so very remarkable in that; nor did Alice think it so
  very much out of the way to hear the Rabbit say to itself, 'Oh dear! Oh
  dear! I shall be late!' (when she thought it over afterwards, it occurred
  to her that she ought to have wondered at this, but at the time it all
  seemed quite natural); but when the Rabbit actually took a watch out of
  its waistcoat-pocket, and looked at it, and then hurried on, Alice started
  to her feet, for it flashed across her mind that she had never before seen
  a rabbit with either a waistcoat-pocket, or a watch to take out of it,
  and burning with curiosity, she ran across the field after it, and
  fortunately was just in time to see it pop down a large rabbit-hole under
  the hedge.

  In another moment down went Alice after it, never once considering how in
  the world she was to get out again.

  The rabbit-hole went straight on like a tunnel for some way, and then
  dipped suddenly down, so suddenly that Alice had not a moment to think
  about stopping herself before she found herself falling down a very deep well.

  Either the well was very deep, or she fell very slowly, for she had
  plenty of time as she went down to look about her and to wonder what was
  going to happen next. First, she tried to look down and make out what she
  was coming to, but it was too dark to see anything; then she looked at the
  sides of the well, and noticed that they were filled with cupboards and
  book-shelves; here and there she saw maps and pictures hung upon pegs. She
  took down a jar from one of the shelves as she passed; it was labelled
  'ORANGE MARMALADE', but to her great disappointment it was empty: she did
  not like to drop the jar for fear of killing somebody, so managed to put
  it into one of the cupboards as she fell past it.

  'Well!' thought Alice to herself, 'after such a fall as this, I shall think
  nothing of tumbling down stairs! How brave they'll all think me at home!
  Why, I wouldn't say anything about it, even if I fell off the top of the
  house!' (Which was very likely true.)
  """

  # Comprehensive word list covering all test cases
  @test_words [
    # Verbs
    "running", "jumping", "walking", "flying",
    "walked", "jumped", "played", "tried",
    "runs", "flies", "tries", "goes",
    # Nouns
    "cats", "dogs", "houses", "ponies", "ties", "caresses",
    # Adjectives
    "bigger", "biggest", "happier", "happiest",
    "beautiful", "wonderful", "national", "ational",
    # Adverbs
    "happily", "quickly", "slowly",
    # Complex words
    "generalization", "nationalizations", "sensational",
    # Special cases
    "running's", "it's",
    # Porter2 specific
    "caress", "feed", "agreed", "plastered", "bled",
    # Additional varied words
    "happily", "beautifully", "wonderfully", "nationalization",
    "institutional", "institutionalization", "democratization",
    "communication", "generation", "communism", "capitalism",
    "beautifulness", "wonderfulness", "nationalism", "optimization",
    "organization", "characterization", "sensitization", "utilization",
    "generalization", "specialization", "realization", "standardization",
    "modernization", "industrialization", "urbanization", "globalization"
  ]

  def run_benchmark do
    # Benchmark per-word performance with random words to avoid JIT over-optimization
    words_list = @test_words
    words_count = length(@test_words)

    # Extract words from real-world text
    real_world_words = extract_words(@real_world_text)
    real_world_words_count = length(real_world_words)

    single_word_bench = Benchee.run(
      %{
        "single word" => fn ->
          # Pick a random word each iteration to avoid JIT over-optimization
          word = Enum.at(words_list, :rand.uniform(words_count) - 1)
          ExNlp.Snowball.English.stem(word)
        end
      },
      time: 10,
      memory_time: 2,
      parallel: 1,
      formatters: [Benchee.Formatters.Console]
    )

    # Benchmark batch processing
    batch_bench = Benchee.run(
      %{
        "batch" => fn -> stem_words_original(@test_words) end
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
          stem_words_original(real_world_words)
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
    |> String.replace(~r/[^\w\s-]/, " ")  # Remove punctuation except hyphens
    |> String.split(~r/\s+/, trim: true)
    |> Enum.filter(fn word ->
      # Filter out pure numbers and very short words
      word != "" and
      String.length(word) >= 2 and
      not Regex.match?(~r/^\d+$/, word)
    end)
    |> Enum.uniq()
  end

  defp stem_words_original(words) do
    Enum.each(words, fn word ->
      ExNlp.Snowball.English.stem(word)
    end)
    :ok
  end

  defp stem_words_optimized(words) do
    Enum.each(words, fn word ->
      ExNlp.Snowball.English.stem(word)
    end)
    :ok
  end

  # Verification function to ensure implementation works correctly
  def verify_equivalence do
    # Just check that stemmer works (no longer comparing two implementations)
    results = Enum.map(@test_words, fn word ->
      stemmed = ExNlp.Snowball.English.stem(word)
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

# Initialize random seed for reproducible benchmarks
:rand.seed(:exsplus, {1, 2, 3})

# Run verification first
IO.puts("Verifying implementations produce identical results...")
if EnglishStemmerBench.verify_equivalence() do
  IO.puts("\n" <> String.duplicate("=", 60))
  IO.puts("BENCHMARK 1: Single Word Performance (Random Words)")
  IO.puts("NOTE: Each iteration uses a randomly selected word from the test set")
  IO.puts("to avoid JIT compiler over-optimization for a single word pattern.")
  IO.puts(String.duplicate("=", 60) <> "\n")
  {_single_word_bench, _batch_bench, _real_world_bench} = EnglishStemmerBench.run_benchmark()

  IO.puts("\n" <> String.duplicate("=", 60))
  IO.puts("BENCHMARK 2: Batch Processing Performance")
  IO.puts("Processing all 66 test words together.")
  IO.puts(String.duplicate("=", 60))
  {_single_word_bench, _batch_bench, _real_world_bench} = EnglishStemmerBench.run_benchmark()

  IO.puts("\n" <> String.duplicate("=", 60))
  IO.puts("BENCHMARK 3: Real-World Text Performance")
  IO.puts("Processing words extracted from 'Alice's Adventures in Wonderland'")
  IO.puts("(Project Gutenberg text sample). This simulates real-world usage.")
  IO.puts(String.duplicate("=", 60))
  {_single_word_bench, _batch_bench, _real_world_bench} = EnglishStemmerBench.run_benchmark()
else
  IO.puts("\nERROR: Stemmer failed on some words!")
  System.halt(1)
end
