
from pathlib import Path
import re

import chromadb
import httpx
from pypdf import PdfReader


# ========================================
# 1. CONFIGURATION
# ========================================

BASE_DIR = Path(__file__).resolve().parent
DOCUMENTS_DIR = BASE_DIR / "documents"
CHROMA_DIR = BASE_DIR / "chroma_data"

OLLAMA_URL = "http://127.0.0.1:11434"
EMBEDDING_MODEL = "embeddinggemma"

# Base vectorielle persistante
client = chromadb.PersistentClient(
    path=str(CHROMA_DIR)
)

collection = client.get_or_create_collection(
    name="smart_documents"
)


# ========================================
# 2. GENERATION DES EMBEDDINGS
# ========================================

def embedding(text):
    response = httpx.post(
        f"{OLLAMA_URL}/api/embed",
        json={
            "model": EMBEDDING_MODEL,
            "input": text
        },
        timeout=120
    )

    response.raise_for_status()

    return response.json()["embeddings"][0]


# ========================================
# 3. LECTURE DES DOCUMENTS
# ========================================

def read_document(file):
    pages = []

    if file.suffix.lower() == ".pdf":
        reader = PdfReader(file)

        for page_num, page in enumerate(
            reader.pages, start=1
        ):
            text = page.extract_text() or ""

            pages.append((page_num, text))

    elif file.suffix.lower() == ".txt":
        text = file.read_text(
            encoding="utf-8-sig"
        )

        pages.append((1, text))

    return pages


# ========================================
# 4. DECOUPAGE DU TEXTE
# ========================================

def split_text(text, size=800, overlap=150):
    text = re.sub(r"\s+", " ", text).strip()

    chunks = []
    step = size - overlap

    for start in range(0, len(text), step):
        chunk = text[start:start + size].strip()

        if chunk:
            chunks.append(chunk)

    return chunks


# ========================================
# 5. INDEXATION DES DOCUMENTS
# ========================================

def index_documents():

    DOCUMENTS_DIR.mkdir(
        parents=True,
        exist_ok=True
    )

    files = sorted(
        file
        for file in DOCUMENTS_DIR.iterdir()
        if file.suffix.lower() in [".pdf", ".txt"]
    )

    if not files:
        print("Aucun document PDF ou TXT trouvé.")
        return

    for file in files:
        print(f"\nIndexation : {file.name}")

        pages = read_document(file)

        # Préparer les passages avant de modifier la base
        passages = []

        for page_num, text in pages:
            chunks = split_text(text)

            for chunk_num, chunk in enumerate(chunks):
                passages.append({
                    "id": f"{file.name}_{page_num}_{chunk_num}",
                    "text": chunk,
                    "page": page_num
                })

        if not passages:
            print(
                f"Aucun texte exploitable dans {file.name}"
            )
            continue

        # Générer les embeddings
        vectors = []

        for passage in passages:
            vector = embedding(passage["text"])
            vectors.append(vector)

        # Supprimer les anciens passages de ce fichier
        old = collection.get(
            where={"source": file.name}
        )

        if old["ids"]:
            collection.delete(ids=old["ids"])

        # Enregistrer dans ChromaDB
        collection.upsert(
            ids=[p["id"] for p in passages],
            documents=[p["text"] for p in passages],
            embeddings=vectors,
            metadatas=[
                {
                    "source": file.name,
                    "page": p["page"]
                }
                for p in passages
            ]
        )

        print(
            f"Indexation terminée : {file.name}"
        )
        print(
            f"Passages enregistrés : {len(passages)}"
        )

    print("\n================================")
    print("INDEXATION TERMINÉE")
    print(
        "Nombre total de passages :",
        collection.count()
    )
    print("================================")


if __name__ == "__main__":
    index_documents()
