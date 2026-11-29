from services.supabase_service import supabase


def save_quiz(
    course_id: str,
    title: str,
    questions: list,
    duration_minutes: int,
    available_from: str,
    available_until: str,
    material_id: str = "",
    learning_objective: str = "",
    allow_chatbot: bool = False,
    include_answer_key: bool = True,
):
    # Create quiz
    quiz = (
        supabase.table("quizzes")
        .insert({
            "course_id": course_id,
            "title": title,
            "duration_minutes": duration_minutes,
            "available_from": available_from,
            "available_until": available_until,
            "allow_chatbot": allow_chatbot,
            "include_answer_key": include_answer_key,
        })
        .execute()
    )

    quiz_id = quiz.data[0]["id"]

    # Save questions
    for q in questions:
        choices = q.get("choices", {})
        supabase.table("quiz_questions").insert({
            "quiz_id": quiz_id,
            "question": q["question"],
            "option_a": choices.get("A", ""),
            "option_b": choices.get("B", ""),
            "option_c": choices.get("C", ""),
            "option_d": choices.get("D", ""),
            "correct_answer": q["answer"],
            "part_name": "Part 1",
            "learning_objective": learning_objective or None,
            "source_material_id": material_id or None,
        }).execute()

    return quiz_id
