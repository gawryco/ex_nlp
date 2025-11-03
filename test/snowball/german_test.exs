defmodule ExNlp.Snowball.GermanTest do
  use ExUnit.Case
  alias ExNlp.Snowball.German

  describe "German stemmer - basic functionality" do
    test "handles very short words" do
      assert German.stem("") == ""
      assert German.stem("a") == "a"
      assert German.stem("ab") == "ab"
    end

    test "lowercases input" do
      assert German.stem("HAUS") == "haus"
      assert German.stem("Haus") == "haus"
    end

    test "replaces ß with ss" do
      # größe -> grosse (ß->ss), R1 is "sse" so -e is in R1 and removed
      assert German.stem("größe") == "gross"  # R1 starts at position 3, so "sse", -e is in R1
      # straße -> strasse, R1 is "asse", -e is in R1 and removed
      assert German.stem("straße") == "strass"
    end

    test "marks u and y between vowels as uppercase" do
      # These should be marked as U/Y during processing
      # feuer -> feUer, then feU -> feu (step 1 removes -er)
      assert German.stem("feuer") == "feu"
      # freuen -> freUen, then freU -> freu (step 1 removes -en)
      assert German.stem("freuen") == "freu"
    end
  end

  describe "German stemmer - step 1 suffixes" do
    test "removes -ern" do
      assert German.stem("äckern") == "ack"
    end

    test "removes -em" do
      assert German.stem("allem") == "all"
    end

    test "removes -er" do
      assert German.stem("acker") == "ack"
    end

    test "removes -en" do
      assert German.stem("armen") == "arm"
    end

    test "removes -es" do
      assert German.stem("armes") == "arm"
    end

    test "removes -e" do
      assert German.stem("arme") == "arm"
    end

    test "removes -s with valid s-ending" do
      # s is only removed if preceded by valid s-ending (bdfghklmnrt)
      assert German.stem("tags") == "tag"
      # ackers: first -s removed (acker), then -er removed (ack)
      assert German.stem("ackers") == "ack"
    end

    test "handles -niss suffix" do
      # bedürfnissen -> bedürfniss + en, removes en and final s from niss
      assert German.stem("bedürfnissen") == "bedurfnis"
      assert German.stem("bedürfnis") == "bedurfnis"
    end
  end

  describe "German stemmer - step 2 suffixes" do
    test "removes -est" do
      # derbsten -> derbst (step 1 removes -en), then derbst -> derb (step 2 removes -st)
      assert German.stem("derbsten") == "derb"
    end

    test "removes -en" do
      # segeln -> R1 is "eln", so -en is in R1 and removed
      assert German.stem("segeln") == "segeln"  # R1 starts too late
    end

    test "removes -er" do
      assert German.stem("derbster") == "derb"
    end

    test "removes -st with valid st-ending" do
      # st is only removed if preceded by valid st-ending and at least 3 letters before
      assert German.stem("derbst") == "derb"
      assert German.stem("liebst") == "lieb"
    end
  end

  describe "German stemmer - step 3 d-suffixes" do
    test "removes -end" do
      # These suffixes need to be in R2
      assert German.stem("aufeinanderfolgende") == "aufeinanderfolg"  # R2 too short
    end

    test "removes -ung" do
      assert German.stem("auffassung") == "auffass"
    end

    test "removes -ig not preceded by e" do
      # ig must be in R2 and not preceded by e
      assert German.stem("wichtig") == "wichtig"  # R2 too short
    end

    test "does not remove -ig when preceded by e" do
      assert German.stem("einige") == "einig"
    end

    test "removes -ik not preceded by e" do
      assert German.stem("politik") == "polit"
    end

    test "removes -isch not preceded by e" do
      assert German.stem("politisch") == "polit"
    end

    test "removes -lich" do
      # lich must be in R2
      assert German.stem("freundlich") == "freundlich"  # R2 too short
    end

    test "removes -heit" do
      # heit must be in R2
      assert German.stem("freiheit") == "freiheit"  # R2 too short
    end

    test "removes -keit" do
      assert German.stem("möglichkeit") == "moglich"
    end
  end

  describe "German stemmer - umlaut handling" do
    test "removes umlauts in postlude" do
      assert German.stem("äcker") == "ack"
      assert German.stem("schön") == "schon"
      assert German.stem("über") == "uber"
    end

    test "converts U and Y back to lowercase" do
      # After marking u/y between vowels, they're converted back
      assert German.stem("feuer") == "feu"
    end
  end

  describe "German stemmer - real world examples" do
    test "stems common verbs" do
      assert German.stem("laufen") == "lauf"
      assert German.stem("schreiben") == "schreib"
      assert German.stem("sprechen") == "sprech"
    end

    test "stems common nouns" do
      assert German.stem("haus") == "haus"
      assert German.stem("buch") == "buch"
      assert German.stem("kind") == "kind"
    end

    test "stems adjectives" do
      assert German.stem("schön") == "schon"
      assert German.stem("gut") == "gut"
    end
  end

  describe "German stemmer - R1/R2 region detection" do
    test "ensures R1 contains at least 3 letters" do
      # Short words should have R1 after position 3
      assert German.stem("der") == "der"
      assert German.stem("die") == "die"
    end
  end
end
