defmodule ExNlp.Snowball.SpanishTest do
  use ExUnit.Case
  alias ExNlp.Snowball.Spanish

  describe "Spanish stemmer - verbs" do
    test "stems gerunds" do
      assert Spanish.stem("caminando") == "camin"
      assert Spanish.stem("corriendo") == "corr"
      assert Spanish.stem("comiendo") == "com"
    end

    test "stems infinitives" do
      assert Spanish.stem("caminar") == "camin"
      assert Spanish.stem("correr") == "corr"
      assert Spanish.stem("comer") == "com"
    end

    test "stems past tense" do
      assert Spanish.stem("caminó") == "camin"
      assert Spanish.stem("corrió") == "corr"
      assert Spanish.stem("comió") == "com"
    end

    test "stems imperfect tense" do
      assert Spanish.stem("caminaba") == "camin"
      assert Spanish.stem("corrían") == "corr"
      assert Spanish.stem("comíamos") == "com"
    end

    test "stems future tense" do
      assert Spanish.stem("caminaré") == "camin"
      assert Spanish.stem("correrás") == "corr"
      assert Spanish.stem("comerán") == "com"
    end
  end

  describe "Spanish stemmer - nouns" do
    test "stems regular plurals" do
      assert Spanish.stem("libros") == "libr"
      assert Spanish.stem("casas") == "cas"
      assert Spanish.stem("coches") == "coch"
    end

    test "stems singular nouns" do
      assert Spanish.stem("libro") == "libr"
      assert Spanish.stem("casa") == "cas"
      assert Spanish.stem("coche") == "coch"
    end
  end

  describe "Spanish stemmer - adjectives" do
    test "stems masculine adjectives" do
      assert Spanish.stem("bonito") == "bonit"
      assert Spanish.stem("bonitos") == "bonit"
      assert Spanish.stem("pequeño") == "pequeñ"
    end

    test "stems feminine adjectives" do
      assert Spanish.stem("bonita") == "bonit"
      assert Spanish.stem("bonitas") == "bonit"
      assert Spanish.stem("pequeña") == "pequeñ"
    end

    test "stems invariant adjectives" do
      assert Spanish.stem("grande") == "grand"
      assert Spanish.stem("grandes") == "grand"
    end
  end

  describe "Spanish stemmer - adverbs" do
    test "stems -mente adverbs" do
      assert Spanish.stem("rápidamente") == "rapid"
      assert Spanish.stem("felizmente") == "feliz"
      assert Spanish.stem("fácilmente") == "facil"
      assert Spanish.stem("lentamente") == "lent"
    end
  end

  describe "Spanish stemmer - attached pronouns" do
    test "removes attached pronouns from verbs" do
      # Step 0 should handle attached pronouns
      result = Spanish.stem("dámelo")
      assert String.length(result) < String.length("dámelo")

      result2 = Spanish.stem("cómpramelo")
      assert String.length(result2) < String.length("cómpramelo")
    end
  end

  describe "Spanish stemmer - accent removal" do
    test "removes accents from final stem" do
      assert Spanish.stem("rápido") == "rap"
      assert Spanish.stem("fácil") == "facil"
      assert Spanish.stem("difícil") == "dificil"
      assert Spanish.stem("José") == "jos"
      assert Spanish.stem("María") == "mar"
    end
  end

  describe "Spanish stemmer - special suffixes" do
    test "handles -ción suffix" do
      assert Spanish.stem("acción") == "accion"
      assert Spanish.stem("nación") == "nacion"
      assert Spanish.stem("educación") == "educ"
    end

    test "handles -idad suffix" do
      assert Spanish.stem("felicidad") == "felic"
      assert Spanish.stem("ciudad") == "ciud"
      assert Spanish.stem("universidad") == "univers"
    end

    test "handles -eza suffix" do
      assert Spanish.stem("belleza") == "bellez"
      assert Spanish.stem("naturaleza") == "naturalez"
    end
  end

  describe "Spanish stemmer - edge cases" do
    test "handles empty and short strings" do
      assert Spanish.stem("") == ""
      assert Spanish.stem("a") == "a"
      assert Spanish.stem("es") == "es"
    end

    test "handles uppercase input" do
      assert Spanish.stem("CORRIENDO") == "corr"
      assert Spanish.stem("CoRrIeNdO") == "corr"
      assert Spanish.stem("BONITA") == "bonit"
    end
  end

  describe "Spanish stemmer - regional variations" do
    test "handles Latin American Spanish" do
      assert Spanish.stem("computadora") == "comput"
      assert Spanish.stem("carro") == "carr"
    end

    test "handles Peninsular Spanish" do
      assert Spanish.stem("ordenador") == "orden"
      assert Spanish.stem("coche") == "coch"
    end
  end

  describe "Spanish stemmer - cognates" do
    test "stems words similar to English" do
      assert Spanish.stem("nacional") == "nacional"
      assert Spanish.stem("internacional") == "internacional"
      assert Spanish.stem("importante") == "import"
    end
  end
end
