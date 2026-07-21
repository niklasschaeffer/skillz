---
name: extract-comfyui-workflow-from-media
description: Extract ComfyUI workflows embedded in PNG/MP4 example files and convert to API format for programmatic use
---

# Extract ComfyUI Workflows from Example Media Files

ComfyUI custom nodes often ship example workflows embedded in `.png` or `.mp4` files ("drag me to ComfyUI" format). The workflow JSON is stored as metadata inside the file, not as a separate `.json`. To use these workflows programmatically (e.g., converting to API format for a launcher script), you must extract it.

## From PNG files

ComfyUI stores the workflow in a PNG `tEXt` chunk with key `workflow` (or `prompt` for API format). Use Pillow:

```python
from PIL import Image
img = Image.open("example.png")
wf = img.info.get("workflow")  # UI format JSON string
api = img.info.get("prompt")   # API format JSON string (if available)
```

If Pillow isn't available, search the raw bytes:
```python
data = open("example.png", "rb").read()
idx = data.find(b'{"last_node_id"')
if idx == -1:
    idx = data.find(b'{"id":')
# Then brace-match to find the end
```

## From MP4 files

MP4 files store the workflow in a metadata atom. Search the raw bytes for the JSON start marker and brace-match to extract:

```python
import json

data = open("example.mp4", "rb").read()
idx = data.find(b'{"id":')
if idx == -1:
    idx = data.find(b'{"last_node_id"')
if idx == -1:
    # Search for 'workflow' marker then find JSON after it
    marker = data.find(b'workflow')
    if marker >= 0:
        idx = data.find(b'{', marker)

# Brace-match to find JSON end
depth = 0
in_string = False
escape = False
end = idx
for i in range(idx, len(data)):
    c = data[i:i+1]
    if escape:
        escape = False
        continue
    if c == b'\\':
        escape = True
        continue
    if c == b'"' and not escape:
        in_string = not in_string
        continue
    if in_string:
        continue
    if c == b'{': depth += 1
    elif c == b'}':
        depth -= 1
        if depth == 0:
            end = i + 1
            break

wf = json.loads(data[idx:end].decode('utf-8', errors='replace'))
```

## Converting UI format to API format

The extracted workflow is in UI format (with `nodes` array containing positions, links, etc.). To convert to API format for the `/prompt` endpoint:

1. Read all nodes and their `class_type` (the `type` field in UI format)
2. Read `widgets_values` for each node's parameters
3. Read the `links` array to map inputs: each link is `[link_id, source_node_id, source_slot, target_node_id, target_slot, type]`
4. Build a dict keyed by string node ID, with `class_type` and `inputs` (referencing other nodes as `["node_id", slot_index]`)

```python
api = {}
links_by_target = {}
for link in wf.get("links", []):
    # link = [id, src_node, src_slot, dst_node, dst_slot, type]
    target = str(link[3])
    links_by_target.setdefault(target, {})[link[4]] = [str(link[1]), link[2]]

for node in wf.get("nodes", []):
    nid = str(node["id"])
    api[nid] = {
        "class_type": node["type"],
        "inputs": {}
    }
    # Map linked inputs
    for inp in node.get("inputs", []):
        slot = inp.get("slot_index", 0)
        if nid in links_by_target and slot in links_by_target[nid]:
            api[nid]["inputs"][inp["name"]] = links_by_target[nid][slot]
    # Add widget values as inputs (need to know node schema to map correctly)
```

Note: widget-to-input mapping requires knowing each node's widget order. The easiest approach is to load the UI workflow in ComfyUI, then use **Workflow → Export (API)** to get the correct API JSON directly.

## Tip: check for dedicated 5B vs 14B examples

LanPaint and similar packs often ship separate example files for different model sizes (e.g., `Wan22_5B_Inpainted_40frames_Drag_Me_to_ComfyUI.mp4` vs the 14B version). Always check for the specific model variant you need — the workflows differ significantly (14B uses dual UNETLoaders + dual samplers, 5B uses a single loader + single sampler).
