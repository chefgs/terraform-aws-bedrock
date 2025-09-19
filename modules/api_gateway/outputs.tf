output "api_gateway_id" {
  description = "The ID of the API Gateway"
  value       = aws_apigatewayv2_api.main.id
}

output "api_gateway_name" {
  description = "The name of the API Gateway"
  value       = aws_apigatewayv2_api.main.name
}

output "api_gateway_invoke_url" {
  description = "The URL to invoke the API Gateway"
  value       = aws_apigatewayv2_stage.main.invoke_url
}

output "api_gateway_stage_name" {
  description = "The name of the API Gateway stage"
  value       = aws_apigatewayv2_stage.main.name
}

output "api_gateway_execution_arn" {
  description = "The execution ARN of the API Gateway"
  value       = aws_apigatewayv2_api.main.execution_arn
}