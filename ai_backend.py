from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import List, Optional
import openai
import os
from dotenv import load_dotenv
import uvicorn

# Load environment variables
load_dotenv()

# Initialize OpenAI client
openai.api_key = os.getenv("OPENAI_API_KEY")

app = FastAPI(title="Emacs AI Assistant Backend")

class Message(BaseModel):
    role: str
    content: str

class ChatRequest(BaseModel):
    messages: List[Message]
    system_prompt: Optional[str] = None

class CodeRequest(BaseModel):
    code: str
    instruction: Optional[str] = None
    action: str  # 'explain' or 'edit'

@app.get("/")
async def health_check():
    return {"status": "healthy"}

@app.post("/chat")
async def chat(request: ChatRequest):
    try:
        # Prepare messages for OpenAI
        messages = [{"role": "system", "content": request.system_prompt or "You are a helpful coding assistant."}]
        messages.extend([{"role": msg.role, "content": msg.content} for msg in request.messages])
        
        # Call OpenAI API
        response = openai.chat.completions.create(
            model="gpt-3.5-turbo",
            messages=messages,
            temperature=0.7,
            max_tokens=500
        )
        
        return {
            "response": response.choices[0].message.content
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/code")
async def handle_code(request: CodeRequest):
    try:
        if request.action == "explain":
            system_prompt = "You are an expert programmer explaining code to beginners. Provide clear, concise explanations."
            prompt = f"Please explain this code in simple terms:\n\n{request.code}"
        elif request.action == "edit":
            if not request.instruction:
                raise HTTPException(status_code=400, detail="Instruction is required for code editing")
            system_prompt = "You are an expert programmer who modifies code based on instructions."
            prompt = f"Original code:\n{request.code}\n\nInstruction: {request.instruction}\n\nPlease provide the modified code:"
        else:
            raise HTTPException(status_code=400, detail="Invalid action")

        response = openai.chat.completions.create(
            model="gpt-3.5-turbo",
            messages=[
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": prompt}
            ],
            temperature=0.7,
            max_tokens=1000
        )
        
        return {
            "response": response.choices[0].message.content
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000) 