#!/bin/bash

# Script to extract Mermaid diagrams from markdown and convert to SVG

INPUT_FILE="/Users/ajitsahu/Project/UCM/comcast/Code-calude/.kiro/specs/gpp-gpc-adchoices-integration/flow-diagrams.md"
OUTPUT_DIR="/Users/ajitsahu/Project/UCM/comcast/Code-calude/.kiro/specs/gpp-gpc-adchoices-integration/diagrams"

# Diagram names
declare -a diagrams=(
    "01-user-consent-flow"
    "02-gpc-detection-flow"
    "03-adchoices-integration-flow"
    "04-partner-sync-flow"
    "05-gpp-generation-flow"
    "06-error-handling-flow"
    "07-multi-tenant-routing-flow"
    "08-consent-lifecycle-flow"
)

# Extract Mermaid blocks from markdown
awk '
/^```mermaid$/ {
    in_mermaid=1
    block_num++
    filename = "/tmp/diagram_" block_num ".mmd"
    next
}
/^```$/ && in_mermaid {
    in_mermaid=0
    next
}
in_mermaid {
    print > filename
}
' "$INPUT_FILE"

# Convert each diagram to SVG
counter=1
for diagram in "${diagrams[@]}"; do
    if [ -f "/tmp/diagram_${counter}.mmd" ]; then
        echo "Converting ${diagram}..."
        mmdc -i "/tmp/diagram_${counter}.mmd" -o "${OUTPUT_DIR}/${diagram}.svg" -b transparent
    fi
    ((counter++))
done

# Clean up temporary files
rm -f /tmp/diagram_*.mmd

echo "Conversion complete! SVG files are in ${OUTPUT_DIR}"
