defmodule ExNlp.Ranking.ReferenceTfidf do
  @moduledoc """
  Reference TF-IDF implementation for benchmarking based on https://github.com/OCannings/tf-idf

  """

  @doc """
  Calculates the tf-idf for a given word within a tokenized list and a corpus
  comprised of tokenized lists.
  """
  def calculate(word, tokenized_text, corpus) when is_list(tokenized_text) do
    tfidf(word, tokenized_text, corpus)
  end

  @doc """
  Calculates the tf-idf for a given word within a text and a corpus (List) of
  texts. An optional tokenizer function can be passed as the last argument.
  """
  def calculate(word, text, corpus, tokenize_fn \\ &tokenize(&1)) do
    text = tokenize_fn.(text)
    corpus = Enum.map(corpus, tokenize_fn)

    tfidf(word, text, corpus)
  end

  @doc """
  Calculates the tf-idf for all words in a given text, returns a list
  of {word, score} tuples.
  """
  def calculate_all(text, corpus, tokenize_fn \\ &tokenize(&1)) do
    Enum.map(tokenize_fn.(text) |> Enum.uniq, fn(word) ->
      {word, calculate(word, text, corpus, tokenize_fn)}
    end)
  end

  @doc """
  Returns the number of times a word appears in a given text
  """
  def word_count(word, text) do
    Enum.reduce(text, 0, fn(cur_word, acc) ->
      if cur_word == word, do: acc + 1, else: acc
    end)
  end

  @doc """
  Splits a string into a tokenized list.
  """
  def tokenize(text) do
    String.split(text, " ")
    |> Enum.filter(fn x -> x != "" end) # remove empty elements
  end

  defp tfidf(word, text, corpus) do
    tf(word, text) * idf(word, corpus)
  end

  defp tf(word, text) do
    word_count(word, text) / length(text)
  end

  defp n_containing(word, corpus) do
    Enum.reduce(corpus, 0, fn(text, acc) ->
      if list_contains(text, word), do: acc + 1, else: acc
    end)
  end

  defp list_contains(list, item) do
    Enum.find_index(list, fn cur_item -> item == cur_item end) != nil
  end

  defp idf(word, corpus) do
    :math.log(length(corpus) / (1 + n_containing(word, corpus)))
  end
end
