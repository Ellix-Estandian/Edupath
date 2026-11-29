from services.search_service import search_chunks
from services.llm_service import ask


def generate_quiz(
    course_id: str,
    topic: str,
    num_questions: int = 5,
    question_type: str = "Multiple Choice",
    material_id: str | None = None,
    learning_objective: str | None = None,
):
    chunks = search_chunks(topic, course_id)

    if material_id:
        selected_chunks = [chunk for chunk in chunks if chunk.get("material_id") == material_id]
        if selected_chunks:
            chunks = selected_chunks

    if not chunks:
        return "[]"

    context = "\n\n".join(
        chunk["chunk_text"]
        for chunk in chunks
    )

    prompt = f"""
You are Modsty AI.

Using ONLY the learning materials below, generate exactly {num_questions} multiple-choice questions.

Question type: {question_type}
- Create every item using the requested question type.
- For Multiple Choice, use four choices and an A–D answer key.
- For True / False, choices must be True and False.
- For Identification or Short Answer, provide the expected answer as the answer field and leave unused choices empty.

Learning objective: {learning_objective or 'Assess the selected topic.'}

Return ONLY valid JSON.

The JSON format must be:

[
  {{
    "question": "...",
    "choices": {{
      "A": "...",
      "B": "...",
      "C": "...",
      "D": "..."
    }},
    "answer": "A",
  }}
]

Rules:
- Do NOT write explanations.
- Do NOT use markdown.
- Do NOT wrap in ```json.
- Return ONLY JSON.
- Generate exactly {num_questions} questions.

Context:
----------------
{context}
----------------
"""
    return ask(prompt)
