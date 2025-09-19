import json
import os
import uuid
import time
import logging
import boto3
from botocore.exceptions import ClientError

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Initialize AWS clients
bedrock_runtime = boto3.client('bedrock-runtime', region_name='us-east-1')
s3 = boto3.client('s3')
dynamodb = boto3.resource('dynamodb')

# Get environment variables
# Default to an Amazon Titan model which is typically available by default.
BEDROCK_MODEL_ID = os.environ.get('BEDROCK_MODEL_ID', 'amazon.titan-text-lite-v1')
S3_BUCKET_NAME = os.environ.get('S3_BUCKET_NAME')
DYNAMODB_TABLE = os.environ.get('DYNAMODB_TABLE')

# Optional fallbacks (comma-separated) to try when model access is denied
FALLBACK_MODEL_IDS = [m.strip() for m in os.environ.get('FALLBACK_MODEL_IDS', 'amazon.titan-text-lite-v1,amazon.titan-text-express-v1').split(',') if m.strip()]

# Initialize DynamoDB table
table = dynamodb.Table(DYNAMODB_TABLE)

# --- Helpers to normalize Bedrock Converse payload/response ---
def _to_text_blocks(content):
    """Normalize any content into a list of Bedrock text content blocks.

    Accepts string or list[dict]. Returns list like: [{"text": "..."}].
    Drops any legacy "type" keys and keeps only supported union keys like "text".
    """
    if content is None:
        return []
    # Already a list of blocks
    if isinstance(content, list):
        blocks = []
        for part in content:
            if isinstance(part, dict):
                # Prefer direct 'text'
                if "text" in part and isinstance(part["text"], str):
                    blocks.append({"text": part["text"]})
                # Legacy format {"type":"text","text":"..."}
                elif part.get("type") == "text" and "text" in part:
                    blocks.append({"text": part["text"]})
        return blocks
    # Simple string
    if isinstance(content, str):
        return [{"text": content}]
    # Fallback stringification
    return [{"text": str(content)}]

def _format_history(history):
    """Convert stored conversation history into Bedrock Converse messages."""
    formatted = []
    for m in history or []:
        try:
            role = m.get("role")
            content = m.get("content")
            if role not in ("user", "assistant"):
                continue
            blocks = _to_text_blocks(content)
            if blocks:
                formatted.append({"role": role, "content": blocks})
        except Exception as e:
            logger.warning(f"Skipping malformed history message: {m}. Error: {e}")
    return formatted

def handler(event, context):
    """
    Lambda handler for the AWS Bedrock chatbot.
    
    Parameters:
    - event: The event dict passed to the Lambda function
    - context: The context object passed to the Lambda function
    
    Returns:
    - A response with the chatbot's reply
    """
    logger.info(f"Received event: {json.dumps(event)}")
    
    try:
        # Parse the request body
        if 'body' in event:
            body = json.loads(event['body']) if isinstance(event['body'], str) else event['body']
        else:
            body = event
        # Extract request parameters
        user_id = body.get('user_id', 'anonymous')
        conversation_id = body.get('conversation_id', str(uuid.uuid4()))
        message = body.get('message', '')
        # Optional: allow client to specify modelId per request
        req_model_id = body.get('model_id')
        
        if not message:
            return format_response(400, {'error': 'Message is required'})
        
        # Get conversation history
        conversation_history = get_conversation_history(user_id, conversation_id)
        
        # Prepare the request to Bedrock
        response = invoke_bedrock_model(message, conversation_history, req_model_id or BEDROCK_MODEL_ID)
        
        # Store the conversation in DynamoDB and S3
        message_id = str(uuid.uuid4())
        timestamp = int(time.time())
        
        # Store user message
        store_message(
            user_id=user_id,
            conversation_id=conversation_id,
            message_id=f"user_{message_id}",
            role="user",
            content=message,
            timestamp=timestamp
        )
        
        # Store assistant message
        store_message(
            user_id=user_id,
            conversation_id=conversation_id,
            message_id=f"assistant_{message_id}",
            role="assistant",
            content=response,
            timestamp=timestamp + 1
        )
        
        # Return the response
        return format_response(200, {
            'conversation_id': conversation_id,
            'message_id': message_id,
            'response': response
        })
    
    except ClientError as e:
        error_message = str(e)
        logger.error(f"AWS service error: {error_message}")
        error_response = {"error": f"AWS service error: {error_message}"}
        if "ValidationException" in error_message:
            logger.error("Validation error detected - likely an issue with message format")
            error_response["suggestion"] = "There might be an issue with the message format"
        if "AccessDeniedException" in error_message and "model" in error_message:
            error_response["suggestion"] = (
                "You may not have access to the requested model in this account/region. "
                "Either request model access in Amazon Bedrock Console (Model access) or set a different modelId. "
                "We recommend amazon.titan-text-lite-v1 or amazon.titan-text-express-v1 as broadly available defaults."
            )
        return format_response(500, error_response)
    except Exception as e:
        logger.error(f"Error processing request: {e}")
        return format_response(500, {'error': f"Error processing request: {str(e)}"})

def invoke_bedrock_model(message, conversation_history, model_id):
    """
    Invoke the Bedrock model to generate a response.
    
    Parameters:
    - message: The user message
    - conversation_history: List of previous messages
    
    Returns:
    - The model's response text
    """
    # Format conversation for Bedrock Converse
    messages = _format_history(conversation_history)
    # Add the current user message
    messages.append({"role": "user", "content": _to_text_blocks(message)})
    
    # Log the conversation history
    logger.info(f"Conversation history length: {len(conversation_history)}")
    logger.info(f"Formatted messages length: {len(messages)}")
    
    # Invoke Bedrock Converse API
    try:
        # System prompt as list of text content blocks
        system_blocks = _to_text_blocks(
            "You are a helpful, concise assistant. Respond in a friendly and helpful manner."
        )
        logger.info(f"Sending request to Bedrock model '{model_id}' with messages: {json.dumps(messages)}")

        response = bedrock_runtime.converse(
            modelId=model_id,
            messages=messages,
            system=system_blocks
        )
        
        # Extract and return the response content
        logger.info(f"Received response from Bedrock: {json.dumps(response)}")
        
        # Converse response shape: {'output': {'message': {'role':'assistant','content':[{'text':...}]}}}
        out_msg = (response or {}).get("output", {}).get("message", {})
        blocks = out_msg.get("content", []) if isinstance(out_msg, dict) else []
        response_text = "".join(
            (b.get("text", "") for b in blocks if isinstance(b, dict) and "text" in b)
        )
        if response_text:
            return response_text
        logger.warning(f"Unexpected response format: {json.dumps(response)}")
        return "I'm sorry, I encountered an issue processing your request."
    
    except ClientError as e:
        error_message = str(e)
        logger.error(f"Error invoking Bedrock with model '{model_id}': {error_message}")
        # If no access to the model, try fallbacks automatically
        if "AccessDeniedException" in error_message and "model" in error_message:
            for alt_model in [m for m in FALLBACK_MODEL_IDS if m != model_id]:
                try:
                    logger.info(f"Retrying with fallback model '{alt_model}'")
                    response = bedrock_runtime.converse(
                        modelId=alt_model,
                        messages=messages,
                        system=system_blocks
                    )
                    out_msg = (response or {}).get("output", {}).get("message", {})
                    blocks = out_msg.get("content", []) if isinstance(out_msg, dict) else []
                    response_text = "".join(
                        (b.get("text", "") for b in blocks if isinstance(b, dict) and "text" in b)
                    )
                    if response_text:
                        logger.info(f"Succeeded with fallback model '{alt_model}'")
                        return response_text
                except ClientError as fe:
                    logger.warning(f"Fallback model '{alt_model}' failed: {fe}")
                    continue
            # If all fallbacks fail, raise original error
            logger.error("All fallback models failed or are inaccessible.")
        if "ValidationException" in error_message:
            logger.error(f"Message format error. Request messages: {json.dumps(messages)}")
        raise

def get_conversation_history(user_id, conversation_id, limit=10):
    """
    Retrieve conversation history from DynamoDB.
    
    Parameters:
    - user_id: The ID of the user
    - conversation_id: The ID of the conversation
    - limit: The maximum number of messages to retrieve
    
    Returns:
    - List of previous messages in the conversation
    """
    try:
        response = table.query(
            KeyConditionExpression="conversation_id = :cid",
            ExpressionAttributeValues={
                ":cid": conversation_id
            },
            Limit=limit * 2,  # Multiply by 2 because we store both user and assistant messages
            ScanIndexForward=False  # Return in descending order (newest first)
        )
        
        # Sort messages by timestamp and format them
        messages = sorted(response.get('Items', []), key=lambda x: x.get('timestamp', 0))
        formatted_messages = [
            {
                'role': item.get('role', 'user'),
                'content': item.get('content', '')
            }
            for item in messages
        ]
        
        return formatted_messages
    
    except ClientError as e:
        logger.error(f"Error retrieving conversation history: {e}")
        return []

def store_message(user_id, conversation_id, message_id, role, content, timestamp):
    """
    Store a message in DynamoDB and S3.
    
    Parameters:
    - user_id: The ID of the user
    - conversation_id: The ID of the conversation
    - message_id: The ID of the message
    - role: The role of the message sender (user or assistant)
    - content: The content of the message (string or structured content)
    - timestamp: The timestamp of the message
    """
    # Ensure content is a string (in case it's a list of blocks from Bedrock)
    if isinstance(content, list):
        # Extract text from content parts
        content_text = ""
        for part in content:
            if isinstance(part, dict) and 'text' in part:
                content_text += part.get('text', '')
        content = content_text
    
    # Store in DynamoDB
    try:
        table.put_item(
            Item={
                'conversation_id': conversation_id,
                'message_id': message_id,
                'user_id': user_id,
                'role': role,
                'content': content,
                'timestamp': timestamp,
                'ttl': timestamp + (86400 * 30)  # 30 days expiration
            }
        )
    except ClientError as e:
        logger.error(f"Error storing message in DynamoDB: {e}")
        raise
    
    # Store in S3 for long-term storage
    try:
        s3.put_object(
            Bucket=S3_BUCKET_NAME,
            Key=f"conversations/{user_id}/{conversation_id}/{message_id}.json",
            Body=json.dumps({
                'conversation_id': conversation_id,
                'message_id': message_id,
                'user_id': user_id,
                'role': role,
                'content': content,
                'timestamp': timestamp
            }),
            ContentType='application/json'
        )
    except ClientError as e:
        logger.error(f"Error storing message in S3: {e}")
        # Continue even if S3 storage fails, as we already have it in DynamoDB

def format_response(status_code, body):
    """
    Format the API Gateway response.
    
    Parameters:
    - status_code: The HTTP status code
    - body: The response body
    
    Returns:
    - Formatted response for API Gateway
    """
    return {
        'statusCode': status_code,
        'headers': {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Headers': 'Content-Type,Authorization',
            'Access-Control-Allow-Methods': 'OPTIONS,POST,GET'
        },
        'body': json.dumps(body)
    }