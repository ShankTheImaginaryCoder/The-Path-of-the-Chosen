from dotenv import load_dotenv
import os
load_dotenv()
from pinecone import Pinecone

pc = Pinecone(api_key=os.getenv("PINECONE_API_KEY"))
index = pc.Index(os.getenv("PINECONE_INDEX_NAME"))
namespace = os.getenv("PINECONE_NAMESPACE")

try:
    from pinecone import SearchQuery
    print("SearchQuery imported!")
    response = index.search_records(
        namespace=namespace,
        query=SearchQuery(
            inputs={"text": "software engineering"},
            top_k=2
        )
    )
    print("search_records worked! Response keys:", response.keys() if hasattr(response, 'keys') else dir(response))
    print(response)
except Exception as e:
    print("search_records failed:", type(e).__name__, str(e))
    # Let's try inference embed
    try:
        emb = pc.inference.embed(
            model="multilingual-e5-large",
            inputs=["software engineering"],
            parameters={"input_type": "query", "truncate": "END"}
        )
        vec = emb[0]['values'] if isinstance(emb, list) else emb.data[0].values
        response = index.query(
            namespace=namespace,
            vector=vec,
            top_k=2,
            include_metadata=True
        )
        print("pc.inference.embed + query worked!")
    except Exception as e2:
        print("inference failed:", type(e2).__name__, str(e2))
