class SolitairGame
  def is_face_up?(card)
    card >= 0
  end

  def find_suit_index(face_up_card)
    face_up_card / RANK_COUNT
  end

  def find_rank_index(face_up_card)
    face_up_card % RANK_COUNT
  end

  def build_card_number(suit_index, rank_index)
    suit_index * RANK_COUNT + rank_index
  end

  def is_red_card?(face_up_card)
    suit_index = find_suit_index(face_up_card)
    suit_index == HEART_SUIT_INDEX || suit_index == DIAMOND_SUIT_INDEX
  end

  def foundation_accepts_card?(suit_index, face_up_card)
    find_suit_index(face_up_card) == suit_index &&
      find_rank_index(face_up_card) == @foundation_card_counts[suit_index]
  end

  def tableau_column_accepts_card?(column_index, face_up_card)
    column_cards = @tableau_columns[column_index]
    return find_rank_index(face_up_card) == KING_RANK_INDEX if column_cards.empty?

    top_card = column_cards.last
    is_face_up?(top_card) &&
      is_red_card?(face_up_card) != is_red_card?(top_card) &&
      find_rank_index(face_up_card) + 1 == find_rank_index(top_card)
  end

  def find_first_face_up_card_index(column_cards)
    card_index = 0
    card_index += 1 while card_index < column_cards.length && !is_face_up?(column_cards[card_index])
    card_index
  end

  def count_face_down_cards(column_cards)
    face_down_card_count = 0
    column_cards.each { |card| face_down_card_count += 1 unless is_face_up?(card) }
    face_down_card_count
  end
end
