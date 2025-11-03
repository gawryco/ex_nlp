defmodule TokenizerBench do
  # Real-world English text samples
  @short_text """
  Hello, world! This is a test.
  """

  @medium_text """
  Alice was beginning to get very tired of sitting by her sister on the bank,
  and of having nothing to do: once or twice she had peeped into the book her
  sister was reading, but it had no pictures or conversations in it, 'and what
  is the use of a book,' thought Alice 'without pictures or conversation?'

  So she was considering in her own mind (as well as she could, for the hot
  day made her feel very sleepy and stupid), whether the pleasure of making
  a daisy-chain would be worth the trouble of getting up and picking the
  daisies, when suddenly a White Rabbit with pink eyes ran close by her.
  """

  @long_text """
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

  def run do
    IO.puts("=" |> String.duplicate(80))
    IO.puts("Tokenizer Performance Benchmark")
    IO.puts("=" |> String.duplicate(80))
    IO.puts("")

    Benchee.run(
      %{
        "Standard.tokenize (short)" => fn ->
          ExNlp.Tokenizer.Standard.tokenize(@short_text)
        end,
        "Whitespace.tokenize (short)" => fn ->
          ExNlp.Tokenizer.Whitespace.tokenize(@short_text)
        end,
        "Whitespace.tokenize_fast (short)" => fn ->
          ExNlp.Tokenizer.Whitespace.tokenize_fast(@short_text)
        end,
        "Regex.tokenize (short)" => fn ->
          ExNlp.Tokenizer.Regex.tokenize(@short_text, ~r/\w+/)
        end,
        "Ngram.tokenize (short)" => fn ->
          ExNlp.Tokenizer.Ngram.tokenize(@short_text, 2, 3)
        end,

        "Standard.tokenize (medium)" => fn ->
          ExNlp.Tokenizer.Standard.tokenize(@medium_text)
        end,
        "Whitespace.tokenize (medium)" => fn ->
          ExNlp.Tokenizer.Whitespace.tokenize(@medium_text)
        end,
        "Whitespace.tokenize_fast (medium)" => fn ->
          ExNlp.Tokenizer.Whitespace.tokenize_fast(@medium_text)
        end,
        "Regex.tokenize (medium)" => fn ->
          ExNlp.Tokenizer.Regex.tokenize(@medium_text, ~r/\w+/)
        end,
        "Ngram.tokenize (medium)" => fn ->
          ExNlp.Tokenizer.Ngram.tokenize(@medium_text, 2, 3)
        end,

        "Standard.tokenize (long)" => fn ->
          ExNlp.Tokenizer.Standard.tokenize(@long_text)
        end,
        "Whitespace.tokenize (long)" => fn ->
          ExNlp.Tokenizer.Whitespace.tokenize(@long_text)
        end,
        "Whitespace.tokenize_fast (long)" => fn ->
          ExNlp.Tokenizer.Whitespace.tokenize_fast(@long_text)
        end,
        "Regex.tokenize (long)" => fn ->
          ExNlp.Tokenizer.Regex.tokenize(@long_text, ~r/\w+/)
        end,
        "Ngram.tokenize (long)" => fn ->
          ExNlp.Tokenizer.Ngram.tokenize(@long_text, 2, 3)
        end
      },
      time: 3,
      memory_time: 2,
      warmup: 1,
      formatters: [Benchee.Formatters.Console]
    )

    IO.puts("")
    IO.puts("=" |> String.duplicate(80))
    IO.puts("Comparison: Standard vs Whitespace Tokenizers")
    IO.puts("=" |> String.duplicate(80))
    IO.puts("")

    # Direct comparison
    Benchee.run(
      %{
        "Standard" => fn ->
          ExNlp.Tokenizer.Standard.tokenize(@medium_text)
        end,
        "Whitespace" => fn ->
          ExNlp.Tokenizer.Whitespace.tokenize(@medium_text)
        end,
        "Whitespace (fast)" => fn ->
          ExNlp.Tokenizer.Whitespace.tokenize_fast(@medium_text)
        end,
        "Regex (word pattern)" => fn ->
          ExNlp.Tokenizer.Regex.tokenize(@medium_text, ~r/\w+/)
        end
      },
      time: 5,
      memory_time: 2,
      warmup: 2,
      formatters: [
        Benchee.Formatters.Console
      ]
    )

    IO.puts("")
    IO.puts("=" |> String.duplicate(80))
    IO.puts("Token Count Comparison")
    IO.puts("=" |> String.duplicate(80))
    IO.puts("")

    token_counts = %{
      "Standard" => length(ExNlp.Tokenizer.Standard.tokenize(@medium_text)),
      "Whitespace" => length(ExNlp.Tokenizer.Whitespace.tokenize(@medium_text)),
      "Whitespace (fast)" => length(ExNlp.Tokenizer.Whitespace.tokenize_fast(@medium_text)),
      "Regex (words)" => length(ExNlp.Tokenizer.Regex.tokenize(@medium_text, ~r/\w+/)),
      "Ngram (2-3)" => length(ExNlp.Tokenizer.Ngram.tokenize(@medium_text, 2, 3))
    }

    Enum.each(token_counts, fn {name, count} ->
      IO.puts("#{String.pad_trailing(name, 20)}: #{count} tokens")
    end)

    IO.puts("")
    IO.puts("=" |> String.duplicate(80))
    IO.puts("Sample Output Comparison")
    IO.puts("=" |> String.duplicate(80))
    IO.puts("")

    sample_text = "Hello, world! I can't believe it's working."

    IO.puts("Text: \"#{sample_text}\"")
    IO.puts("")

    IO.puts("Standard:")
    ExNlp.Tokenizer.Standard.tokenize(sample_text)
    |> Enum.map(& &1.text)
    |> Enum.join(", ")
    |> IO.puts()

    IO.puts("")
    IO.puts("Whitespace:")
    ExNlp.Tokenizer.Whitespace.tokenize(sample_text)
    |> Enum.map(& &1.text)
    |> Enum.join(", ")
    |> IO.puts()

    IO.puts("")
    IO.puts("Whitespace (fast):")
    ExNlp.Tokenizer.Whitespace.tokenize_fast(sample_text)
    |> Enum.map(& &1.text)
    |> Enum.join(", ")
    |> IO.puts()

    IO.puts("")
    IO.puts("Regex (words):")
    ExNlp.Tokenizer.Regex.tokenize(sample_text, ~r/\w+/)
    |> Enum.map(& &1.text)
    |> Enum.join(", ")
    |> IO.puts()

    IO.puts("")
    IO.puts("Benchmark complete!")
  end
end

# Run if executed directly
TokenizerBench.run()
