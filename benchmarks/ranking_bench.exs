defmodule RankingBench do
  # Sample corpus for benchmarking
  @corpus [
    "The quick brown fox jumps over the lazy dog",
    "A brown dog is running in the park",
    "The fox and the dog are friends",
    "Python is a programming language",
    "Java is also a programming language",
    "The weather today is nice",
    "Machine learning uses algorithms",
    "Deep learning is a subset of machine learning",
    "Natural language processing helps computers understand text",
    "Text analysis involves tokenization and stemming"
  ]

  @query_words ["programming", "learning", "dog", "fox"]
  @query_string "programming learning"

  # Pre-processed tokens for token-based benchmarks
  @processing_opts ExNlp.Ranking.ProcessingOptions.new(
    stem: true,
    language: :english,
    remove_stopwords: true,
    stopword_language: :english
  )

  defp preprocess_corpus(corpus) do
    Enum.map(corpus, fn doc ->
      doc
      |> ExNlp.Tokenizer.word_tokenize()
      |> ExNlp.Ranking.Base.process_tokens(@processing_opts)
    end)
  end

  defp preprocess_query(query) when is_list(query) do
    query
    |> Enum.map(fn word ->
      ExNlp.Ranking.Base.process_tokens([word], @processing_opts)
      |> List.first()
    end)
  end

  defp preprocess_query(query) when is_binary(query) do
    query
    |> ExNlp.Tokenizer.word_tokenize()
    |> ExNlp.Ranking.Base.process_tokens(@processing_opts)
  end

  defp preprocess_document(doc) do
    doc
    |> ExNlp.Tokenizer.word_tokenize()
    |> ExNlp.Ranking.Base.process_tokens(@processing_opts)
  end

  # Simple tokenization for reference implementation (no stemming/stopwords)
  defp simple_tokenize(text) do
    text
    |> ExNlp.Tokenizer.word_tokenize()
  end

  # Run TF-IDF token-based benchmarks
  def run_tfidf_tokens do
    processed_corpus = preprocess_corpus(@corpus)
    processed_doc = preprocess_document(List.first(@corpus))
    processed_word = preprocess_query(List.first(@query_words)) |> List.first()

    # For reference comparison - simple tokenized (no processing)
    simple_corpus = Enum.map(@corpus, &simple_tokenize/1)
    simple_doc = simple_tokenize(List.first(@corpus))
    simple_word = List.first(simple_tokenize(List.first(@query_words)))

    IO.puts("\n" <> String.duplicate("=", 80))
    IO.puts("TF-IDF: TOKEN-BASED BENCHMARKS (Pre-processed tokens)")
    IO.puts(String.duplicate("=", 80) <> "\n")

    Benchee.run(
      %{
        # Reference implementation (simple tokenization, no processing)
        "Reference TF-IDF (simple tokenize)" => fn ->
          ExNlp.Ranking.ReferenceTfidf.calculate(simple_word, simple_doc, simple_corpus)
        end,

        # Our implementation - standard TF-IDF
        "ExNlp TF-IDF: Standard (normalized TF × standard IDF)" => fn ->
          ExNlp.Ranking.TfIdf.calculate_from_tokens(
            processed_word,
            processed_doc,
            processed_corpus
          )
        end,

        # Raw TF × Standard IDF
        "ExNlp TF-IDF: Raw TF × Standard IDF" => fn ->
          ExNlp.Ranking.TfIdf.calculate_from_tokens(
            processed_word,
            processed_doc,
            processed_corpus,
            tf_variant: :raw,
            idf_variant: :standard
          )
        end,

        # Normalized TF × BM25 IDF
        "ExNlp TF-IDF: Normalized TF × BM25 IDF" => fn ->
          ExNlp.Ranking.TfIdf.calculate_from_tokens(
            processed_word,
            processed_doc,
            processed_corpus,
            tf_variant: :normalized,
            idf_variant: :bm25
          )
        end,

        # Raw TF × BM25 IDF
        "ExNlp TF-IDF: Raw TF × BM25 IDF" => fn ->
          ExNlp.Ranking.TfIdf.calculate_from_tokens(
            processed_word,
            processed_doc,
            processed_corpus,
            tf_variant: :raw,
            idf_variant: :bm25
          )
        end,

        # TF-IDF with sublinear TF
        "ExNlp TF-IDF: Sublinear TF × Standard IDF" => fn ->
          ExNlp.Ranking.TfIdf.calculate_from_tokens(
            processed_word,
            processed_doc,
            processed_corpus,
            sublinear_tf: true
          )
        end,

        # TF-IDF with smoothed IDF
        "ExNlp TF-IDF: Normalized TF × Smoothed IDF" => fn ->
          ExNlp.Ranking.TfIdf.calculate_from_tokens(
            processed_word,
            processed_doc,
            processed_corpus,
            smooth_idf: true
          )
        end
      },
      memory_time: 1.5,
      reduction_time: 1.5,
      time: 5,
      warmup: 2,
      formatters: [Benchee.Formatters.Console]
    )
  end

  # Run TF-IDF string-based benchmarks
  def run_tfidf_strings do
    IO.puts("\n" <> String.duplicate("=", 80))
    IO.puts("TF-IDF: STRING-BASED BENCHMARKS (Tokenization included)")
    IO.puts(String.duplicate("=", 80) <> "\n")

    word = List.first(@query_words)
    doc = List.first(@corpus)

    # Reference tokenizer (simple split on space)
    reference_tokenizer = &ExNlp.Ranking.ReferenceTfidf.tokenize/1

    Benchee.run(
      %{
        # Reference implementation
        "Reference TF-IDF (default tokenizer)" => fn ->
          ExNlp.Ranking.ReferenceTfidf.calculate(word, doc, @corpus)
        end,

        # Our implementation using reference tokenizer (fair comparison)
        "ExNlp TF-IDF: Standard (reference tokenizer, no processing)" => fn ->
          ExNlp.Ranking.TfIdf.calculate(word, doc, @corpus, tokenizer: reference_tokenizer)
        end,

        # Our implementation with standard tokenizer (no processing)
        "ExNlp TF-IDF: Standard (standard tokenizer, no processing)" => fn ->
          ExNlp.Ranking.TfIdf.calculate(word, doc, @corpus)
        end,

        # Our implementation - standard TF-IDF with processing
        "ExNlp TF-IDF: Standard (with processing)" => fn ->
          ExNlp.Ranking.TfIdf.calculate(word, doc, @corpus,
            stem: true,
            language: :english,
            remove_stopwords: true
          )
        end
      },
      memory_time: 1.5,
      reduction_time: 1.5,
      time: 5,
      warmup: 2,
      formatters: [Benchee.Formatters.Console]
    )
  end

  # Run BM25 token-based benchmarks
  def run_bm25_tokens do
    processed_corpus = preprocess_corpus(@corpus)
    processed_query = preprocess_query(@query_string)

    IO.puts("\n" <> String.duplicate("=", 80))
    IO.puts("BM25: TOKEN-BASED BENCHMARKS (Pre-processed tokens)")
    IO.puts(String.duplicate("=", 80) <> "\n")


    Benchee.run(
      %{
        # ExNlp implementation
        "ExNlp BM25: Full algorithm (tokens)" => fn ->
          ExNlp.Ranking.Bm25.score_from_tokens(processed_corpus, processed_query)
        end,

        # ExNlp with custom k1 and b
        "ExNlp BM25: Custom k1=1.5, b=0.8 (tokens)" => fn ->
          ExNlp.Ranking.Bm25.score_from_tokens(processed_corpus, processed_query, k1: 1.5, b: 0.8)
        end
      },
      memory_time: 1.5,
      reduction_time: 1.5,
      time: 5,
      warmup: 2,
      formatters: [Benchee.Formatters.Console]
    )
  end

  # Run BM25 string-based benchmarks
  def run_bm25_strings do
    IO.puts("\n" <> String.duplicate("=", 80))
    IO.puts("BM25: STRING-BASED BENCHMARKS (Tokenization included)")
    IO.puts(String.duplicate("=", 80) <> "\n")

    # Convert query words to a simple list for reference BM25
    query_list = @query_words

    Benchee.run(
      %{
        # Reference implementation (uses substring matching, not tokenization)
        "Reference BM25 (substring matching)" => fn ->
          ExNlp.Ranking.ReferenceBm25.bm25(@corpus, query_list)
        end,

        # Reference with custom k1 and b
        "Reference BM25: Custom k1=1.5, b=0.8" => fn ->
          ExNlp.Ranking.ReferenceBm25.bm25(@corpus, query_list, k1: 1.5, b: 0.8)
        end,

        # ExNlp implementation - no processing (closest to reference)
        "ExNlp BM25: Standard (no processing)" => fn ->
          ExNlp.Ranking.Bm25.score(@corpus, @query_string)
        end,

        # ExNlp implementation - with processing
        "ExNlp BM25: Standard (with processing)" => fn ->
          ExNlp.Ranking.Bm25.score(@corpus, @query_string,
            stem: true,
            language: :english,
            remove_stopwords: true
          )
        end,

        # ExNlp with custom k1 and b
        "ExNlp BM25: Custom k1=1.5, b=0.8" => fn ->
          ExNlp.Ranking.Bm25.score(@corpus, @query_string, k1: 1.5, b: 0.8,
            stem: true,
            language: :english,
            remove_stopwords: true
          )
        end
      },
      memory_time: 1.5,
      reduction_time: 1.5,
      time: 5,
      warmup: 2,
      formatters: [Benchee.Formatters.Console]
    )
  end

  # Run all benchmarks
  def run do
    run_tfidf_tokens()
    run_tfidf_strings()
    run_bm25_tokens()
    run_bm25_strings()
  end
end

RankingBench.run()
