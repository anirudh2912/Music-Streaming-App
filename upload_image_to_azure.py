import os
from azure.storage.blob import BlobServiceClient
import uuid

# Azure Blob Storage configuration
connection_string = "YOUR_AZURE_STORAGE_CONNECTION_STRING"
container_name = "music-files"  # or whatever your container name is

def upload_image_to_azure(image_path):
    """
    Upload an image to Azure Blob Storage and return the URL
    """
    try:
        # Create blob service client
        blob_service_client = BlobServiceClient.from_connection_string(connection_string)
        container_client = blob_service_client.get_container_client(container_name)
        
        # Generate unique filename
        file_extension = os.path.splitext(image_path)[1]
        unique_filename = f"{uuid.uuid4()}{file_extension}"
        
        # Upload the file
        with open(image_path, "rb") as data:
            blob_client = container_client.get_blob_client(unique_filename)
            blob_client.upload_blob(data, overwrite=True)
        
        # Return the full URL
        blob_url = f"https://websonix.blob.core.windows.net/{container_name}/{unique_filename}"
        print(f"Image uploaded successfully!")
        print(f"URL: {blob_url}")
        return blob_url
        
    except Exception as e:
        print(f"Error uploading image: {e}")
        return None

if __name__ == "__main__":
    # Replace with the path to your image
    image_path = "/path/to/your/image.jpg"
    
    if os.path.exists(image_path):
        url = upload_image_to_azure(image_path)
        if url:
            print(f"\nUse this URL in your database: {url}")
    else:
        print(f"Image not found at: {image_path}") 