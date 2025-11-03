defmodule ExNlp.Ranking.TfIdf do
  @moduledoc """
  Term Frequency-Inverse Document Frequency (TF-IDF) implementation.

  TF-IDF is a numerical statistic that reflects how important a word is to a
  document in a collection or corpus. It is often used as a weighting factor
  in information retrieval and text mining.

  This implementation integrates with ExNlp's tokenizers and stemmers for
  flexible text processing.

  ## Examples

      iex> documents = [
      ...>   "The quick brown fox jumps over the lazy dog",
      ...>   "A brown dog is running in the park",
      ...>   "The fox and the dog are friends"
      ...> ]
      iex> ExNlp.Ranking.TfIdf.calculate("fox", "The quick brown fox", documents)
      0.07192051811294521

      # With stemming
      iex> documents = [
      ...>   "The quick brown fox jumps over the lazy dog",
      ...>   "A brown dog is running in the park",
      ...>   "The fox and the dog are friends"
      ...> ]
      ...> ExNlp.Ranking.TfIdf.calculate("jump", "The fox is jumping", documents, stem: true, language: :english)
      0.17328679513998632

      # Calculate TF-IDF for all words in a document
      iex> documents = [
      ...>   "The quick brown fox jumps over the lazy dog",
      ...>   "A brown dog is running in the park",
      ...>   "The fox and the dog are friends"
      ...> ]
      ...> ExNlp.Ranking.TfIdf.calculate_all("The quick brown fox", documents)
      [{"quick", 0.17328679513998632}, {"brown", 0.07192051811294521}, {"fox", 0.07192051811294521}, {"the", 0.0}]

  Reference: https://en.wikipedia.org/wiki/Tf-idf
  """

  alias ExNlp.Ranking.{Base, TfIdfOptions, ProcessingOptions}
  alias ExNlp.Normalize

  @typedoc """
  Options for TF-IDF calculation. Can be a keyword list or a `TfIdfOptions` struct.

  Keyword list options:
  - `:stem` - If `true`, apply stemming to words (default: `false`)
  - `:language` - Language for stemming (default: `:english`)
  - `:tokenizer` - Custom tokenizer function (default: uses `Tokenizer.word_tokenize/1`)
  - `:remove_stopwords` - If `true`, remove stop words (default: `false`)
  - `:stopword_language` - Language for stop words (default: `:english`)
  - `:smooth_idf` - If `true`, use smoothed IDF (adds 1 to prevent division by zero, default: `false`)
  - `:sublinear_tf` - If `true`, use log scaling for TF: `1 + log(tf)` instead of raw tf (default: `false`)
  - `:normalize` - Normalization method: `:l2`, `:l1`, or `nil` (default: `nil`)
  - `:tf_variant` - Term frequency variant: `:normalized` or `:raw` (default: `:normalized`)
  - `:idf_variant` - IDF variant: `:standard` or `:bm25` (default: `:standard`)

  Alternatively, you can pass a `TfIdfOptions` struct created with `TfIdfOptions.new/1`.
  """
  @type options :: keyword() | TfIdfOptions.t()

  @doc """
  Calculates TF-IDF score for a word in a document within a corpus.

  ## Arguments

  - `word` - The word to calculate TF-IDF for
  - `document` - The document text (string) or pre-tokenized list
  - `corpus` - List of documents (strings or pre-tokenized lists)
  - `opts` - Options (see `t:options/0`)

  ## Examples

      iex> documents = ["dog hat", "dog", "cat mat", "duck"]
      iex> ExNlp.Ranking.TfIdf.calculate("dog", "nice dog dog", documents)
      0.3405504158439938

      # With tokenized input
      iex> tokenized_doc = ["nice", "dog", "dog"]
      iex> tokenized_corpus = [["dog", "hat"], ["dog"], ["cat", "mat"], ["duck"]]
      iex> ExNlp.Ranking.TfIdf.calculate("dog", tokenized_doc, tokenized_corpus)
      0.3405504158439938

      # With pre-processed tokens (faster, skips tokenization/processing)
      iex> processed_doc = ["nice", "dog", "dog"]
      iex> processed_corpus = [["dog", "hat"], ["dog"], ["cat", "mat"]]
      iex> ExNlp.Ranking.TfIdf.calculate_from_tokens("dog", processed_doc, processed_corpus)
      0.19178804830118723
  """
  @spec calculate(String.t(), String.t() | [String.t()], [String.t()] | [[String.t()]], options()) ::
          float()
  def calculate(word, document, corpus, opts \\ []) do
    calculate_word(word, document, corpus, opts)
  end

  # Internal function for word-level calculation
  defp calculate_word(word, document, corpus, opts) do
    opts = normalize_options(opts)
    %TfIdfOptions{processing: %ProcessingOptions{} = proc} = opts
    tokenizer = ProcessingOptions.get_tokenizer(proc)

    # Tokenize and process
    doc_tokens = Base.tokenize_and_process(document, tokenizer, proc)

    corpus_tokens = Enum.map(corpus, fn doc ->
      Base.tokenize_and_process(doc, tokenizer, proc)
    end)

    word = Base.maybe_stem(word, proc.stem, proc.language) |> Normalize.lowercase()

    # Include current document in corpus for IDF calculation (standard TF-IDF practice)
    all_docs = [doc_tokens | corpus_tokens]

    tf_idf(word, doc_tokens, all_docs, opts)
  end

  @doc """
  Calculates TF-IDF score from pre-processed token lists.

  This is more efficient when you already have tokenized and processed documents,
  as it skips the tokenization and processing steps.

  ## Arguments

  - `word` - The word to calculate TF-IDF for (should already be processed)
  - `document` - Pre-processed token list
  - `corpus` - List of pre-processed token lists
  - `opts` - Options (see `t:options/0`)

  ## Examples

      iex> processed_doc = ["nice", "dog", "dog"]
      ...> processed_corpus = [["dog", "hat"], ["dog"], ["cat", "mat"]]
      ...> ExNlp.Ranking.TfIdf.calculate_from_tokens("dog", processed_doc, processed_corpus)
      0.19178804830118723

      # With BM25 variant
      iex> processed_doc2 = ["nice", "dog", "dog"]
      ...> processed_corpus2 = [["dog", "hat"], ["dog"], ["cat", "mat"]]
      ...> ExNlp.Ranking.TfIdf.calculate_from_tokens("dog", processed_doc2, processed_corpus2,
      ...>   tf_variant: :raw, idf_variant: :bm25
      ...> )
      0.7133498878774648
  """
  @spec calculate_from_tokens(String.t(), [String.t()], [[String.t()]], options()) :: float()
  def calculate_from_tokens(word, document, corpus, opts \\ [])
      when is_list(document) and is_list(corpus) do
    calculate_word_from_tokens(word, document, corpus, opts)
  end

  # Internal function for word-level calculation from tokens
  defp calculate_word_from_tokens(word, document, corpus, opts)
      when is_list(document) and is_list(corpus) do
    opts = normalize_options(opts)
    # Lowercase the word to match processed tokens
    word = Normalize.lowercase(word)
    # Include current document in corpus for IDF calculation (standard TF-IDF practice)
    all_docs = [document | corpus]
    tf_idf(word, document, all_docs, opts)
  end

  @doc """
  Scores documents against a query using TF-IDF.

  Returns a list of scores, one for each document. Higher scores indicate
  greater relevance. The score is the sum of TF-IDF scores for all query terms.

  ## Arguments

  - `documents` - List of document texts (strings) or pre-tokenized lists
  - `query` - Query as a list of keywords or a single string
  - `opts` - Options (see `t:options/0`)

  ## Examples

      iex> documents = [
      ...>   "The quick brown fox jumps over the lazy dog",
      ...>   "A brown dog is running in the park",
      ...>   "The fox and the dog are friends"
      ...> ]
      iex> query = ["brown", "fox"]
      iex> ExNlp.Ranking.TfIdf.score(documents, query)
      [0.06392934943372908, 0.035960259056472606, 0.04109743892168297]

      # Query as a single string
      iex> documents = ["The quick brown fox", "A brown dog", "The fox and dog"]
      ...> ExNlp.Ranking.TfIdf.score(documents, "brown fox")
      [0.14384103622589042, 0.09589402415059362, 0.07192051811294521]
  """
  @spec score([String.t()] | [[String.t()]], [String.t()] | String.t(), options()) :: [float()]
  def score(documents, query, opts \\ []) do
    opts = normalize_options(opts)
    %TfIdfOptions{processing: %ProcessingOptions{} = proc} = opts
    tokenizer = ProcessingOptions.get_tokenizer(proc)

    # Tokenize and process documents
    tokenized_docs = Enum.map(documents, fn doc ->
      Base.tokenize_and_process(doc, tokenizer, proc)
    end)

    # Tokenize and process query
    query_tokens = Base.tokenize_and_process(query, tokenizer, proc)

    # Score each document
    Enum.map(tokenized_docs, fn doc ->
      score_document_tokens(doc, query_tokens, tokenized_docs, opts)
    end)
  end

  @doc """
  Scores a single document against a query using TF-IDF.

  ## Examples

      iex> documents = ["The quick brown fox", "A brown dog"]
      iex> query = ["brown", "fox"]
      iex> ExNlp.Ranking.TfIdf.score_document("The quick brown fox", query, documents)
      0.07192051811294521

      # With options
      iex> documents = ["The quick brown fox", "A brown dog"]
      ...> query = ["brown", "fox"]
      ...> ExNlp.Ranking.TfIdf.score_document("The quick brown fox", query, documents,
      ...>   tf_variant: :raw, idf_variant: :bm25
      ...> )
      0.46203545959655873
  """
  @spec score_document(String.t() | [String.t()], [String.t()] | String.t(),
                       [String.t()] | [[String.t()]], options()) :: float()
  def score_document(document, query, corpus, opts \\ []) do
    opts = normalize_options(opts)
    %TfIdfOptions{processing: %ProcessingOptions{} = proc} = opts
    tokenizer = ProcessingOptions.get_tokenizer(proc)

    # Tokenize and process
    doc_tokens = Base.tokenize_and_process(document, tokenizer, proc)

    corpus_tokens = Enum.map(corpus, fn doc ->
      Base.tokenize_and_process(doc, tokenizer, proc)
    end)

    query_tokens = Base.tokenize_and_process(query, tokenizer, proc)

    # Include current document in corpus for IDF calculation
    all_docs = [doc_tokens | corpus_tokens]

    score_document_tokens(doc_tokens, query_tokens, all_docs, opts)
  end

  @doc """
  Scores documents from pre-processed token lists using TF-IDF.

  This is more efficient when you already have tokenized and processed documents,
  as it skips the tokenization and processing steps.

  ## Arguments

  - `documents` - List of pre-processed token lists
  - `query` - Pre-processed token list
  - `opts` - Options (TF-IDF specific options are used, processing options ignored)

  ## Examples

      iex> processed_docs = [["brown", "fox"], ["brown", "dog"], ["fox", "dog"]]
      iex> processed_query = ["brown", "fox"]
      iex> ExNlp.Ranking.TfIdf.score_from_tokens(processed_docs, processed_query)
      [0.28768207245178085, 0.14384103622589042, 0.14384103622589042]
  """
  @spec score_from_tokens([[String.t()]], [String.t()], options()) :: [float()]
  def score_from_tokens(documents, query, opts \\ []) when is_list(documents) and is_list(query) do
    opts = normalize_options(opts)

    # Score each document
    Enum.map(documents, fn doc ->
      score_document_tokens(doc, query, documents, opts)
    end)
  end

  @doc """
  Scores a single document from pre-processed tokens against a query.

  ## Arguments

  - `document` - Pre-processed token list
  - `query` - Pre-processed token list
  - `corpus` - List of pre-processed token lists (for IDF calculation)
  - `opts` - Options (TF-IDF specific options are used)

  ## Examples

      iex> processed_doc = ["brown", "fox"]
      iex> processed_query = ["brown", "fox"]
      iex> processed_corpus = [["brown", "dog"], ["fox", "dog"]]
      iex> ExNlp.Ranking.TfIdf.score_document_from_tokens(processed_doc, processed_query, processed_corpus)
      0.28768207245178085
  """
  @spec score_document_from_tokens([String.t()], [String.t()], [[String.t()]], options()) :: float()
  def score_document_from_tokens(document, query, corpus, opts \\ [])
      when is_list(document) and is_list(query) and is_list(corpus) do
    opts = normalize_options(opts)

    # Include current document in corpus for IDF calculation
    all_docs = [document | corpus]

    score_document_tokens(document, query, all_docs, opts)
  end

  # Private helper to score a document against query tokens
  defp score_document_tokens(doc_tokens, query_tokens, corpus, %TfIdfOptions{} = opts) do
    Enum.reduce(query_tokens, 0.0, fn keyword, score ->
      calculate_word_from_tokens(keyword, doc_tokens, corpus, opts) + score
    end)
  end

  @doc """
  Calculates TF-IDF scores for all words in a document.

  Returns a list of `{word, score}` tuples sorted by score (descending).

  **Note**: This function is slower than `calculate_from_tokens/4` because it performs
  tokenization and processing. For better performance, use pre-processed tokens
  with `calculate_from_tokens/4` or process tokens once and reuse them.

  ## Examples

      iex> documents = ["dog hat", "dog", "cat mat", "duck"]
      iex> ExNlp.Ranking.TfIdf.calculate_all("nice dog", documents)
      [{"nice", 0.8047189562170501}, {"dog", 0.25541281188299536}]

      # Custom tokenizer
      iex> tokenizer = fn text -> String.split(text, ",") |> Enum.map(&String.trim/1) end
      iex> ExNlp.Ranking.TfIdf.calculate_all("nice,dog", ["dog,hat", "dog", "cat,mat"], tokenizer: tokenizer)
      [{"nice", 0.6931471805599453}, {"dog", 0.14384103622589042}]
  """
  @spec calculate_all(String.t() | [String.t()], [String.t()] | [[String.t()]], options()) ::
          [{String.t(), float()}]
  def calculate_all(document, corpus, opts \\ []) do
    opts = normalize_options(opts)
    %TfIdfOptions{processing: %ProcessingOptions{} = proc} = opts
    tokenizer = ProcessingOptions.get_tokenizer(proc)

    # Tokenize and process
    doc_tokens = Base.tokenize_and_process(document, tokenizer, proc)

    corpus_tokens = Enum.map(corpus, fn doc ->
      Base.tokenize_and_process(doc, tokenizer, proc)
    end)

    # Get unique words from document
    unique_words = doc_tokens |> Enum.uniq()

    # Calculate TF-IDF for each word
    scores = unique_words
    |> Enum.map(fn word ->
      {word, calculate_word_from_tokens(word, doc_tokens, corpus_tokens, opts)}
    end)

    # Apply normalization if requested
    scores = case opts.normalize do
      nil -> scores
      normalize_method ->
        normalized_scores = scores
        |> Enum.map(fn {_word, score} -> score end)
        |> tf_idf_vectorized(normalize_method)

        Enum.zip(unique_words, normalized_scores)
        |> Enum.map(fn {word, score} -> {word, score} end)
    end

    Enum.sort_by(scores, fn {_word, score} -> score end, :desc)
  end

  @doc """
  Returns the term frequency (TF) of a word in a document.

  ## Arguments

  - `word` - The word to calculate TF for
  - `document` - List of tokens representing the document
  - `variant` - `:normalized` (default) for normalized TF, `:raw` for raw count
  - `sublinear` - If `true`, apply log scaling: `1 + log(tf)` (only for normalized)

  ## Examples

      # Normalized TF (default)
      iex> ExNlp.Ranking.TfIdf.term_frequency("dog", ["nice", "dog", "dog"])
      0.6666666666666666

      # Raw TF count
      iex> ExNlp.Ranking.TfIdf.term_frequency("dog", ["nice", "dog", "dog"], :raw)
      2

      # Sublinear normalized TF
      iex> ExNlp.Ranking.TfIdf.term_frequency("dog", ["nice", "dog", "dog"], :normalized, true)
      0.5945348918918356

      iex> ExNlp.Ranking.TfIdf.term_frequency("cat", ["nice", "dog", "dog"])
      0.0
  """
  @spec term_frequency(String.t(), [String.t()], :normalized | :raw, boolean()) ::
          float() | non_neg_integer()
  def term_frequency(word, document, variant \\ :normalized, sublinear \\ false)
      when is_list(document) do
    word_count = Enum.count(document, &(&1 == word))

    case variant do
      :raw ->
        word_count

      :normalized ->
        total_words = length(document)

        if total_words == 0 do
          0.0
        else
          tf = word_count / total_words

          if sublinear && tf > 0 do
            1.0 + :math.log(tf)
          else
            tf
          end
        end
    end
  end

  @doc """
  Returns the raw term frequency (count) of a word in a document.

  This is a convenience function. For consistency, use `term_frequency/4` with
  `variant: :raw` instead.

  ## Examples

      iex> ExNlp.Ranking.TfIdf.raw_term_frequency("dog", ["nice", "dog", "dog"])
      2

      iex> ExNlp.Ranking.TfIdf.raw_term_frequency("cat", ["nice", "dog", "dog"])
      0
  """
  @spec raw_term_frequency(String.t(), [String.t()]) :: non_neg_integer()
  def raw_term_frequency(word, document) when is_list(document) do
    term_frequency(word, document, :raw)
  end

  @doc """
  Returns the inverse document frequency (IDF) of a word in a corpus.

  IDF measures how rare or common a word is across the entire corpus.
  Common words have lower IDF, rare words have higher IDF.

  ## Arguments

  - `word` - The word to calculate IDF for
  - `corpus` - List of documents (each document is a list of tokens)
  - `variant` - `:standard` (default) for standard TF-IDF IDF, `:bm25` for BM25 variant
  - `smooth` - If `true`, use smoothed IDF (only applies to `:standard` variant)

  ## Examples

      # Standard IDF
      iex> corpus = [["dog", "hat"], ["dog"], ["cat", "mat"], ["duck"]]
      iex> ExNlp.Ranking.TfIdf.inverse_document_frequency("dog", corpus)
      0.6931471805599453

      # BM25 variant IDF
      iex> corpus = [["dog", "hat"], ["dog"], ["cat", "mat"]]
      ...> ExNlp.Ranking.TfIdf.inverse_document_frequency("dog", corpus, :bm25)
      0.47000362924573563

      # Smoothed standard IDF
      iex> corpus = [["dog", "hat"], ["dog"], ["cat", "mat"]]
      ...> ExNlp.Ranking.TfIdf.inverse_document_frequency("dog", corpus, :standard, true)
      1.2876820724517808

      iex> corpus = [["dog", "hat"], ["dog"], ["cat", "mat"]]
      ...> ExNlp.Ranking.TfIdf.inverse_document_frequency("unique", corpus)
      1.791759469228055
  """
  @spec inverse_document_frequency(String.t(), [[String.t()]], :standard | :bm25, boolean()) ::
          float()
  def inverse_document_frequency(word, corpus, variant \\ :standard, smooth \\ false)
      when is_list(corpus) do
    total_docs = length(corpus)

    if total_docs == 0 do
      0.0
    else
      docs_containing = Enum.count(corpus, fn doc -> word in doc end)

      case variant do
        :bm25 ->
          # BM25 IDF formula: log((total_docs - docs_containing + 0.5) / (docs_containing + 0.5) + 1.0)
          :math.log((total_docs - docs_containing + 0.5) / (docs_containing + 0.5) + 1.0)

        :standard ->
          if smooth do
            # Smoothed IDF: log((total_docs + 1) / (docs_containing + 1)) + 1
            # This prevents division by zero and is more stable
            :math.log((total_docs + 1.0) / (docs_containing + 1.0)) + 1.0
          else
            # Standard IDF: log(total_docs / docs_containing)
            # Per Wikipedia: https://en.wikipedia.org/wiki/Tf%E2%80%93idf
            # IDF(t, D) = log(N / df(t)) where N is total docs, df(t) is docs containing term
            if docs_containing > 0 do
              :math.log(total_docs / docs_containing)
            else
              # Handle edge case: term doesn't appear in any document
              :math.log(total_docs / 0.5)
            end
          end
      end
    end
  end

  @doc """
  Batch calculate IDF for multiple terms.

  More efficient than calling `inverse_document_frequency/4` repeatedly
  when you need IDF values for many terms.

  ## Arguments

  - `terms` - List of terms to calculate IDF for
  - `corpus` - List of tokenized documents
  - `opts` - Options (see `t:options/0`)

  ## Examples

      iex> terms = ["search", "engine"]
      iex> corpus = [["search", "engine"], ["engine", "query"]]
      iex> idf_map = ExNlp.Ranking.TfIdf.batch_idf(terms, corpus)
      iex> Map.has_key?(idf_map, "search")
      true
      iex> idf_map["engine"]
      0.0
  """
  @spec batch_idf([String.t()], [[String.t()]], options()) :: %{String.t() => float()}
  def batch_idf(terms, corpus, opts \\ [])
      when is_list(terms) and is_list(corpus) do
    opts = normalize_options(opts)

    terms
    |> Enum.map(fn term ->
      idf = inverse_document_frequency(term, corpus, opts.idf_variant, opts.smooth_idf)
      {term, idf}
    end)
    |> Map.new()
  end

  @doc """
  Calculate term frequencies for all terms in a document at once.

  Returns a map of `term => tf`. More efficient than calling
  `term_frequency/4` repeatedly for each term in a document.

  ## Arguments

  - `doc_tokens` - List of tokens in the document
  - `variant` - `:normalized` (default) for normalized TF, `:raw` for raw count
  - `sublinear` - If `true`, apply log scaling (only for normalized variant)

  ## Examples

      iex> tokens = ["search", "engine", "search"]
      iex> freqs = ExNlp.Ranking.TfIdf.document_term_frequencies(tokens)
      iex> freqs["search"]
      0.6666666666666666
      iex> freqs["engine"]
      0.3333333333333333

      # Raw frequencies
      iex> tokens = ["search", "engine", "search"]
      iex> freqs = ExNlp.Ranking.TfIdf.document_term_frequencies(tokens, :raw)
      iex> freqs["search"]
      2
      iex> freqs["engine"]
      1
  """
  @spec document_term_frequencies([String.t()], :normalized | :raw, boolean()) ::
          %{String.t() => float() | non_neg_integer()}
  def document_term_frequencies(doc_tokens, variant \\ :normalized, sublinear \\ false)
      when is_list(doc_tokens) do
    frequencies = Enum.frequencies(doc_tokens)
    doc_length = length(doc_tokens)

    case variant do
      :raw ->
        frequencies

      :normalized ->
        if doc_length == 0 do
          %{}
        else
          frequencies
          |> Enum.map(fn {term, count} ->
            tf = count / doc_length

            tf_final =
              if sublinear && tf > 0 do
                1.0 + :math.log(tf)
              else
                tf
              end

            {term, tf_final}
          end)
          |> Map.new()
        end
    end
  end

  # Private functions

  defp tf_idf(word, document, corpus, %TfIdfOptions{} = opts) do
    tf = case opts.tf_variant do
      :raw -> term_frequency(word, document, :raw)
      :normalized -> term_frequency(word, document, :normalized, opts.sublinear_tf)
    end

    idf = inverse_document_frequency(word, corpus, opts.idf_variant, opts.smooth_idf)

    # Convert raw TF to float for multiplication
    tf_float = if is_integer(tf), do: tf * 1.0, else: tf
    tf_float * idf
  end

  defp tf_idf_vectorized(term_scores, normalize) do
    Base.normalize(term_scores, normalize)
  end

  defp normalize_options(opts) when is_list(opts), do: TfIdfOptions.new(opts)
  defp normalize_options(%TfIdfOptions{} = opts), do: opts
end
