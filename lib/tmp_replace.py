import os

def find_matching_bracket(text, start_idx):
    count = 0
    for i in range(start_idx, len(text)):
        if text[i] == '(':
            count += 1
        elif text[i] == ')':
            count -= 1
            if count == 0:
                return i
    return -1

lib_dir = r"c:\Users\gchak\Documents\pwa rider\lib\screens"

for filename in os.listdir(lib_dir):
    if not filename.endswith('.dart'):
        continue
    filepath = os.path.join(lib_dir, filename)
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    # Skip files that don't need wrapping or are already wrapped
    if 'ResponsiveLayout(' in content:
        continue

    # Determine if we should wrap
    import_statement = "import '../widgets/responsive_layout.dart';\n"
    new_content = content
    
    # We want to wrap the body of Scaffold or the main content of SafeArea
    # Search for child: SingleChildScrollView( or body: SingleChildScrollView( or body: Column(
    
    # Actually, wrapping Scaffold.body is mostly safe for screens that don't depend on full width
    # But wait, dashboard_screen has bottomNavigationBar and body: Column.
    # It's better to wrap SingleChildScrollView directly if present, otherwise skip and do manually.
    
    idx = content.find('child: SingleChildScrollView(')
    if idx == -1:
        idx = content.find('body: SingleChildScrollView(')
        if idx == -1:
            idx = content.find('body: Column(') # mainly for dashboard?
            
    if idx != -1:
        # Find the open bracket of the widget
        bracket_start = content.find('(', idx)
        if bracket_start != -1:
            bracket_end = find_matching_bracket(content, bracket_start)
            if bracket_end != -1:
                # Add import
                if "import '../widgets/responsive_layout.dart';" not in new_content:
                    lines = new_content.split('\n')
                    for i, line in enumerate(lines):
                        if line.startswith('import '):
                            lines.insert(i, import_statement.strip())
                            break
                    new_content = '\n'.join(lines)
                
                # Recalculate positions after import
                offset = len(new_content) - len(content)
                idx += offset
                bracket_start += offset
                bracket_end += offset
                
                # We need to wrap the whole instance.
                # E.g. child: SingleChildScrollView(...)
                # Replace the prefix before widget with child: ResponsiveLayout( child: <widget>
                
                # Find the prefix (e.g. "child: " or "body: ")
                prefix_idx = new_content.rfind(':', 0, bracket_start)
                word_start = new_content.rfind(' ', 0, prefix_idx)
                
                # Insert ending bracket
                # We insert `),` or just `)` after bracket_end
                
                part1 = new_content[:bracket_end+1]
                part2 = new_content[bracket_end+1:]
                
                # Determine how it was invoked
                # Just insert `)`
                new_content = part1 + ",\n)" + part2
                
                # Now insert ResponsiveLayout
                # We replace exactly at idx
                if 'child:' in new_content[idx:idx+15]:
                    new_content = new_content[:idx] + 'child: ResponsiveLayout( child: ' + new_content[idx+7:]
                elif 'body:' in new_content[idx:idx+15]:
                    new_content = new_content[:idx] + 'body: ResponsiveLayout( child: ' + new_content[idx+6:]
                
                with open(filepath, 'w', encoding='utf-8') as f:
                    f.write(new_content)
                print(f"Wrapped {filename}")
