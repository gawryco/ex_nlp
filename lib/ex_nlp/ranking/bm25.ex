defmodule ExNlp.Ranking.Bm25 do
  @moduledoc """
  BM25 ranking algorithm implementation.

  BM25 (Best Matching 25) is a ranking function used to rank documents based on
  their relevance to a given search query. It is considered one of the most effective
  ranking functions for text-based information retrieval.

  This implementation integrates with ExNlp's tokenizers and stemmers for flexible
  text processing.

  ## Examples

      iex> documents = [
      ...>   "BM25 is a ranking function",
      ...>   "used by search engines",
      ...>   "to rank matching documents"
      ...> ]
      iex> query = ["ranking", "search", "function"]
      iex> ExNlp.Ranking.Bm25.score(documents, query)
      [1.8455076734299591, 1.0126973514850315, 0.0]

      # With stemming
      iex> documents = ["BM25 is a ranking function", "used by search engines", "to rank matching documents"]
      ...> query = ["ranking", "search"]
      ...> ExNlp.Ranking.Bm25.score(documents, query, stem: true, language: :english)
      [0.4421744669877645, 1.0126973514850315, 0.48527450528621086]

      # Score a single document
      iex> documents = ["BM25 is a ranking function", "used by search engines", "to rank matching documents"]
      ...> query = ["ranking", "search", "function"]
      ...> ExNlp.Ranking.Bm25.score_document("BM25 is a ranking function", query, documents)
      1.304211142369371

      # With options
      iex> documents = ["BM25 is a ranking function", "used by search engines"]
      ...> query = ["ranking", "search"]
      ...> ExNlp.Ranking.Bm25.score_document("BM25 is a ranking function", query, documents, k1: 1.5, b: 0.8)
      0.4462059771320275

  Reference: https://en.wikipedia.org/wiki/Okapi_BM25
  """

  alias ExNlp.Ranking.{Base, TfIdf, Bm25Options, ProcessingOptions}

  @typedoc """
  Options for BM25 calculation. Can be a keyword list or a `Bm25Options` struct.

  Keyword list options:
  - `:k1` - Float. Controls term frequency saturation (default: `1.2`)
  - `:b` - Float. Controls length normalization (default: `0.75`)
  - `:stem` - If `true`, apply stemming to words (default: `false`)
  - `:language` - Language for stemming (default: `:english`)
  - `:tokenizer` - Custom tokenizer function (default: uses `Tokenizer.word_tokenize/1`)
  - `:remove_stopwords` - If `true`, remove stop words (default: `false`)
  - `:stopword_language` - Language for stop words (default: `:english`)

  Alternatively, you can pass a `Bm25Options` struct created with `Bm25Options.new/1`.
  """
  @type options :: keyword() | Bm25Options.t()

  @doc """
  Scores documents against a query using BM25.

  Returns a list of scores, one for each document. Higher scores indicate
  greater relevance.

  ## Arguments

  - `documents` - List of document texts (strings) or pre-tokenized lists
  - `query` - Query as a list of keywords or a single string
  - `opts` - Options (see `t:options/0`)

  ## Examples

      iex> documents = [
      ...>   "BM25 is a ranking function",
      ...>   "used by search engines",
      ...>   "to rank matching documents"
      ...> ]
      iex> query = ["ranking", "search", "function"]
      iex> ExNlp.Ranking.Bm25.score(documents, query)
      [1.8455076734299591, 1.0126973514850315, 0.0]

      # Query as a single string
      iex> documents = ["BM25 is a ranking function", "used by search engines", "to rank matching documents"]
      ...> ExNlp.Ranking.Bm25.score(documents, "ranking search function")
      [1.8455076734299591, 1.0126973514850315, 0.0]

      # Custom k1 and b parameters
      iex> documents = ["BM25 is a ranking function", "used by search engines", "to rank matching documents"]
      ...> query = ["ranking", "search", "function"]
      ...> ExNlp.Ranking.Bm25.score(documents, query, k1: 1.5, b: 0.8)
      [1.8267593537467681, 1.0184329304434858, 0.0]
  """
  @spec score([String.t()] | [[String.t()]], [String.t()] | String.t(), options()) ::
          [float()]
  def score(documents, query, opts \\ []) do
    opts = normalize_options(opts)
    %Bm25Options{processing: %ProcessingOptions{} = proc} = opts
    tokenizer = ProcessingOptions.get_tokenizer(proc)

    # Tokenize and process documents
    tokenized_docs = Enum.map(documents, fn doc ->
      Base.tokenize_and_process(doc, tokenizer, proc)
    end)

    # Tokenize and process query
    query_tokens = Base.tokenize_and_process(query, tokenizer, proc)

    # Calculate average document length
    doc_lengths = Enum.map(tokenized_docs, &length/1)
    avg_doc_length = case doc_lengths do
      [] -> 1.0
      _ -> Enum.sum(doc_lengths) / length(doc_lengths)
    end

    # Score each document
    tokenized_docs
    |> Enum.with_index()
    |> Enum.map(fn {doc, _index} ->
      score_document_tokens(doc, query_tokens, tokenized_docs, avg_doc_length, opts)
    end)
  end

  @doc """
  Scores a single document against a query.

  ## Examples

      iex> documents = ["BM25 is a ranking function", "used by search engines"]
      iex> query = ["ranking", "search"]
      iex> ExNlp.Ranking.Bm25.score_document("BM25 is a ranking function", query, documents)
      0.4495686888437472

      # With options
      iex> documents = ["BM25 is a ranking function", "used by search engines"]
      ...> query = ["ranking", "search"]
      ...> ExNlp.Ranking.Bm25.score_document("BM25 is a ranking function", query, documents, k1: 1.5, b: 0.8)
      0.4462059771320275
  """
  @spec score_document(String.t() | [String.t()], [String.t()] | String.t(), [String.t()] | [[String.t()]], options()) ::
          float()
  def score_document(document, query, corpus, opts \\ []) do
    opts = normalize_options(opts)
    %Bm25Options{processing: %ProcessingOptions{} = proc} = opts
    tokenizer = ProcessingOptions.get_tokenizer(proc)

    # Tokenize and process
    doc_tokens = Base.tokenize_and_process(document, tokenizer, proc)

    corpus_tokens = Enum.map(corpus, fn doc ->
      Base.tokenize_and_process(doc, tokenizer, proc)
    end)

    query_tokens = Base.tokenize_and_process(query, tokenizer, proc)

    # Calculate average document length
    doc_lengths = Enum.map(corpus_tokens, &length/1)
    avg_doc_length = case doc_lengths do
      [] -> max(1.0, length(doc_tokens) / 1.0)
      _ -> Enum.sum(doc_lengths) / length(doc_lengths)
    end

    # Include current document in corpus for IDF calculation
    all_docs = [doc_tokens | corpus_tokens]

    score_document_tokens(doc_tokens, query_tokens, all_docs, avg_doc_length, opts)
  end

  @doc """
  Scores documents from pre-processed token lists using BM25.

  This is more efficient when you already have tokenized and processed documents,
  as it skips the tokenization and processing steps.

  ## Arguments

  - `documents` - List of pre-processed token lists
  - `query` - Pre-processed token list
  - `opts` - Options (only `:k1` and `:b` are used, other processing options ignored)

  ## Examples

      iex> processed_docs = [["bm25", "ranking", "function"], ["search", "engines"]]
      iex> processed_query = ["ranking", "search"]
      iex> ExNlp.Ranking.Bm25.score_from_tokens(processed_docs, processed_query)
      [0.64072428455121, 0.7549127709068711]

      # With custom k1 and b
      iex> processed_docs = [["bm25", "ranking", "function"], ["search", "engines"]]
      ...> processed_query = ["ranking", "search"]
      ...> ExNlp.Ranking.Bm25.score_from_tokens(processed_docs, processed_query, k1: 1.5, b: 0.8)
      [0.6324335589050596, 0.7667557307079041]
  """
  @spec score_from_tokens([[String.t()]], [String.t()], options()) :: [float()]
  def score_from_tokens(documents, query, opts \\ []) when is_list(documents) and is_list(query) do
    opts = normalize_options(opts)

    # Calculate average document length
    doc_lengths = Enum.map(documents, &length/1)
    avg_doc_length = case doc_lengths do
      [] -> 1.0
      _ -> Enum.sum(doc_lengths) / length(doc_lengths)
    end

    # Score each document
    documents
    |> Enum.map(fn doc ->
      score_document_tokens(doc, query, documents, avg_doc_length, opts)
    end)
  end

  @doc """
  Scores a single document from pre-processed tokens against a query.

  ## Arguments

  - `document` - Pre-processed token list
  - `query` - Pre-processed token list
  - `corpus` - List of pre-processed token lists (for IDF calculation)
  - `opts` - Options (only `:k1` and `:b` are used)

  ## Examples

      iex> processed_doc = ["bm25", "ranking", "function"]
      iex> processed_query = ["ranking", "search"]
      iex> processed_corpus = [["bm25", "ranking", "function"], ["search", "engines"]]
      iex> ExNlp.Ranking.Bm25.score_document_from_tokens(processed_doc, processed_query, processed_corpus)
      0.4344571362775708
  """
  @spec score_document_from_tokens([String.t()], [String.t()], [[String.t()]], options()) ::
          float()
  def score_document_from_tokens(document, query, corpus, opts \\ [])
      when is_list(document) and is_list(query) and is_list(corpus) do
    opts = normalize_options(opts)

    # Calculate average document length
    doc_lengths = Enum.map(corpus, &length/1)
    avg_doc_length = case doc_lengths do
      [] -> max(1.0, length(document) / 1.0)
      _ -> Enum.sum(doc_lengths) / length(doc_lengths)
    end

    # Include current document in corpus for IDF calculation
    all_docs = [document | corpus]

    score_document_tokens(document, query, all_docs, avg_doc_length, opts)
  end

  @doc """
  Calculate BM25 score for a single term in a document.

  Useful for inverted index construction where you score terms individually.
  This is more efficient than scoring entire documents when you only need
  per-term scores.

  ## Arguments

  - `term_tf` - Term frequency in document (pass pre-computed for efficiency)
  - `doc_length` - Length of document in tokens
  - `idf` - Pre-computed IDF for this term
  - `avg_doc_length` - Average document length in corpus
  - `opts` - BM25 parameters (k1, b)

  ## Examples

      iex> ExNlp.Ranking.Bm25.score_term(2, 10, 1.5, 15.0, k1: 1.2, b: 0.75)
      2.2758620689655173
  """
  @spec score_term(non_neg_integer(), integer(), float(), float(), options()) :: float()
  def score_term(term_tf, doc_length, idf, avg_doc_length, opts \\ [])
      when is_integer(term_tf) and is_integer(doc_length) and is_float(idf) and is_float(avg_doc_length) do
    opts = normalize_options(opts)

    # BM25 formula for single term
    idf *
      (term_tf * (opts.k1 + 1)) /
      (term_tf + opts.k1 * (1 - opts.b + opts.b * doc_length / avg_doc_length))
  end

  @doc """
  Calculate BM25 normalization factor for a document.

  Returns the length normalization component of the BM25 formula.
  Useful for pre-computing per-document normalization factors.

  ## Arguments

  - `doc_length` - Length of document in tokens
  - `avg_doc_length` - Average document length in corpus
  - `opts` - BM25 parameters (only `b` is used)

  ## Examples

      iex> ExNlp.Ranking.Bm25.normalization_factor(10, 15.0, b: 0.75)
      0.75
  """
  @spec normalization_factor(integer(), float(), options()) :: float()
  def normalization_factor(doc_length, avg_doc_length, opts \\ [])
      when is_integer(doc_length) and is_float(avg_doc_length) do
    opts = normalize_options(opts)
    1 - opts.b + opts.b * doc_length / avg_doc_length
  end

  @doc """
  Batch calculate IDF for multiple terms using BM25 variant.

  More efficient than calling `inverse_document_frequency/4` repeatedly
  when you need IDF values for many terms.

  ## Arguments

  - `terms` - List of terms to calculate IDF for
  - `corpus` - List of tokenized documents
  - `opts` - Options (currently unused, reserved for future extensions)

  ## Examples

      iex> terms = ["search", "engine", "ranking"]
      iex> corpus = [["search", "engine"], ["engine", "ranking"], ["search"]]
      iex> idf_map = ExNlp.Ranking.Bm25.batch_idf(terms, corpus)
      iex> Map.has_key?(idf_map, "search")
      true
      iex> Map.has_key?(idf_map, "engine")
      true
  """
  @spec batch_idf([String.t()], [[String.t()]], options()) :: %{String.t() => float()}
  def batch_idf(terms, corpus, opts \\ [])
      when is_list(terms) and is_list(corpus) do
    _opts = normalize_options(opts)

    terms
    |> Enum.map(fn term ->
      idf = TfIdf.inverse_document_frequency(term, corpus, :bm25)
      {term, idf}
    end)
    |> Map.new()
  end

  # Private functions

  @spec score_document_tokens([String.t()], [String.t()], [[String.t()]], float(), Bm25Options.t()) :: float()
  defp score_document_tokens(doc_tokens, query_tokens, corpus, avg_doc_length, %Bm25Options{} = opts) do
    doc_length = length(doc_tokens)

    Enum.reduce(query_tokens, 0.0, fn keyword, score ->
      # Use TF-IDF module's functions
      idf = TfIdf.inverse_document_frequency(keyword, corpus, :bm25)
      tf = TfIdf.raw_term_frequency(keyword, doc_tokens)

      # BM25 formula
      idf * (tf * (opts.k1 + 1)) / (tf + opts.k1 * (1 - opts.b + opts.b * doc_length / avg_doc_length)) + score
    end)
  end

  defp normalize_options(opts) when is_list(opts), do: Bm25Options.new(opts)
  defp normalize_options(%Bm25Options{} = opts), do: opts
end
