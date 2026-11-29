from fastapi import FastAPI  # type: ignore[import-not-found]
from services.llm_service import load_model
from services.llm_service import ask
from services.pdf_service import extract_text
from services.chunk_service import chunk_text
from services.embedding_service import create_embedding
from services.search_service import search_chunks
from services.rag_service import ask_rag
from services.rag_service import index_pdf
from pydantic import BaseModel
from services.presentation_service import create_presentation
from fastapi.responses import FileResponse
from services.presentation_ai_service import generate_slide_content
from services.slide_parser import parse_slides
import uuid
from services.quiz_ai_service import generate_quiz
import json
from typing import Optional
from services.quiz_save_service import save_quiz
from services.exam_ai_service import generate_exam
from services.exam_export_service import export_exam_to_docx
from services.exam_pdf_service import export_exam_to_pdf
from services.supabase_service import supabase

class IndexRequest(BaseModel):
    material_id: str
    pdf_path: str

class SaveQuizRequest(BaseModel):
    course_id: str
    title: str
    questions: list
    duration_minutes: int
    available_from: str
    available_until: str
    material_id: str = ""
    learning_objective: str = ""
    allow_chatbot: bool = False
    include_answer_key: bool = True

app = FastAPI(title="Modsty AI Backend")


@app.get("/generate-learning-objective")
def generate_learning_objective(course_id: str, topic: str, material_id: str = ""):
    chunks = search_chunks(topic, course_id)
    if material_id:
        matching = [chunk for chunk in chunks if chunk.get("material_id") == material_id]
        if matching:
            chunks = matching
    context = "\n".join(chunk["chunk_text"] for chunk in chunks)
    objective = ask(
        "Write one concise, measurable learning objective beginning with an action verb. "
        "Use only this material and return only the objective.\n"
        f"Topic: {topic}\nMaterial:\n{context}"
    )
    return {"objective": objective.strip()}


@app.on_event("startup")
def startup():
    load_model("models/Llama-3.2-3B-Instruct-Q4_K_M.gguf")
    print("✅ Llama model loaded.")


@app.get("/")
def root():
    return {
        "message": "Modsty AI Backend is running"
    }


@app.get("/health")
def health():
    return {
        "status": "ok"
    }

@app.get("/ask")
def ask_ai(question: str):
    answer = ask(question)

    return {
        "question": question,
        "answer": answer,
    }

@app.get("/test-chunks")
def test_chunks():

    text = extract_text("uploads/oop.pdf")

    chunks = chunk_text(text)

    return {
        "total_characters": len(text),
        "total_chunks": len(chunks),
        "first_chunk": chunks[0],
        "last_chunk": chunks[-1]
    }

@app.get("/test-embedding")
def test_embedding():

    vector = create_embedding(
        "Object-Oriented Programming"
    )

    return {
        "dimensions": len(vector),
        "preview": vector[:10]
    }

@app.get("/index-test")
def index_test():

    count = index_pdf(
        material_id="621b2271-389f-4e5f-831b-3686fe5dd67c",
        pdf_path="uploads/oop.pdf"
    )

    return {
        "chunks_saved": count
    }

@app.get("/search")
def search(question: str, course_id: str):
    return search_chunks(question, course_id)

@app.get("/rag")
def rag(question: str, course_id: str):
    return {
        "answer": ask_rag(question, course_id)
    }


@app.get("/professor-course-chat")
def professor_course_chat(question: str, course_id: str):
    quizzes = supabase.table("quizzes").select("id,title").eq("course_id", course_id).execute().data
    summaries = []
    for quiz in quizzes:
        attempts = supabase.table("quiz_attempts").select("score,total_items").eq("quiz_id", quiz["id"]).execute().data
        if attempts:
            average = sum((item["score"] / item["total_items"] * 100) for item in attempts if item["total_items"]) / len(attempts)
            summaries.append(f'{quiz["title"]}: {average:.0f}% average across {len(attempts)} submissions')
    analytics_context = "\n".join(summaries) or "No student submissions yet; use the demo analytics available in the app."
    answer = ask_rag(
        "You are advising the professor for this course. Use this assessment context when relevant: "
        f"{analytics_context}\nProfessor question: {question}",
        course_id,
    )
    return {"answer": answer}

@app.post("/index-material")
def index_material(request: IndexRequest):
    count = index_pdf(
        material_id=request.material_id,
        pdf_path=request.pdf_path,
    )

    return {
        "success": True,
        "chunks_saved": count,
    }

@app.get("/presentation-test")
def presentation_test():
    file = create_presentation("Object-Oriented Programming")

    return FileResponse(
        file,
        media_type="application/vnd.openxmlformats-officedocument.presentationml.presentation",
        filename="presentation.pptx",
    )

@app.get("/presentation-content")
def presentation_content(course_id: str, topic: str):
    return {
        "slides": generate_slide_content(course_id, topic)
    }

@app.get("/generate-presentation")
def generate_presentation(course_id: str, topic: str):

    ai_text = generate_slide_content(
        course_id,
        topic,
    )

    slides = parse_slides(ai_text)

    output = f"generated_{uuid.uuid4()}.pptx"

    create_presentation(
        slides,
        output,
    )

    return FileResponse(
        output,
        media_type="application/vnd.openxmlformats-officedocument.presentationml.presentation",
        filename="presentation.pptx",
    )

@app.get("/generate-quiz")
def generate_quiz_endpoint(
    course_id: str,
    topic: str,
    num_questions: int = 5,
    question_type: str = "Multiple Choice",
    material_id: str = "",
    learning_objective: str = "",
):
    ai_output = generate_quiz(
        course_id=course_id,
        topic=topic,
        num_questions=num_questions,
        question_type=question_type,
        material_id=material_id or None,
        learning_objective=learning_objective or None,
    )

    try:
        quiz = json.loads(ai_output)
    except Exception:
        return {
            "success": False,
            "raw_output": ai_output,
        }

    return {
        "success": True,
        "quiz": quiz,
    }

@app.post("/save-generated-quiz")
def save_generated_quiz(request: SaveQuizRequest):

    quiz_id = save_quiz(
        request.course_id,
        request.title,
        request.questions,
        request.duration_minutes,
        request.available_from,
        request.available_until,
        request.material_id,
        request.learning_objective,
        request.allow_chatbot,
        request.include_answer_key,
    )

    return {
        "success": True,
        "quiz_id": quiz_id,
    }

@app.get("/generate-exam")
def generate_exam_endpoint(
    course_id: str,
    topic: str,
    mcq: int = 10,
    tf: int = 5,
    identification: int = 5,
    essay: int = 2,
    parts: Optional[str] = None,
):
    exam = generate_exam(
        course_id=course_id,
        topic=topic,
        mcq=mcq,
        tf=tf,
        identification=identification,
        essay=essay,
        parts=_parse_exam_parts(parts),
    )

    return {
        "exam": exam,
    }

@app.get("/download-exam")
def download_exam(
    course_id: str,
    topic: str,
    mcq: int = 10,
    tf: int = 5,
    identification: int = 5,
    essay: int = 2,
    parts: Optional[str] = None,
    title: str = "",
):
    exam = generate_exam(
        course_id=course_id,
        topic=topic,
        mcq=mcq,
        tf=tf,
        identification=identification,
        essay=essay,
        parts=_parse_exam_parts(parts),
    )

    output = "generated_exam.docx"

    export_exam_to_docx(
        exam,
        output,
        title or "Modsty AI Generated Examination",
    )

    return FileResponse(
        output,
        media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        filename="Generated Examination.docx",
    )

@app.get("/download-exam-pdf")
def download_exam_pdf(
    course_id: str,
    topic: str,
    mcq: int = 10,
    tf: int = 5,
    identification: int = 5,
    essay: int = 2,
    parts: Optional[str] = None,
    title: str = "",
):
    exam = generate_exam(
        course_id=course_id,
        topic=topic,
        mcq=mcq,
        tf=tf,
        identification=identification,
        essay=essay,
        parts=_parse_exam_parts(parts),
    )

    output = "generated_exam.pdf"

    export_exam_to_pdf(
        exam,
        output,
        title or "Modsty AI Generated Examination",
    )

    return FileResponse(
        output,
        media_type="application/pdf",
        filename="Generated Examination.pdf",
    )


def _parse_exam_parts(parts: Optional[str]):
    if not parts:
        return None
    try:
        parsed = json.loads(parts)
        return parsed if isinstance(parsed, list) else None
    except json.JSONDecodeError:
        return None
