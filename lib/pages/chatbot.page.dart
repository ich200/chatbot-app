@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: const Color(0xFFF5F7FA), // Light gray background
    appBar: AppBar(
      title: Text(
        "SBR ChatBot",
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      backgroundColor: const Color(0xFF6C63FF), // Purple
      actions: [
        IconButton(
          onPressed: () {
            Navigator.of(context).pop();
            Navigator.pushNamed(context, '/');
          },
          icon: const Icon(Icons.logout),
          color: Colors.white,
        )
      ],
    ),
    body: Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: scrollController,
            itemCount: messages.length,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            itemBuilder: (context, index) {
              final msg = messages[index];
              final isUser = msg['role'] == 'user';
              final hasImage = msg.containsKey('image');
              final hasImageUrl = msg.containsKey('imageUrl');

              return Container(
                alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                  child: Card(
                    color: isUser ? const Color(0xFF6C63FF) : Colors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (hasImage)
                            GestureDetector(
                              onTap: () => showFullImage(msg['image'], isBase64: true),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  base64Decode(msg['image']),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          if (hasImageUrl)
                            GestureDetector(
                              onTap: () => showFullImage(msg['imageUrl']),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  msg['imageUrl'],
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          if (msg['content'] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                msg['content'],
                                style: TextStyle(
                                  color: isUser ? Colors.white : Colors.black87,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              if (attachedImageBase64 != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Stack(
                    alignment: Alignment.topLeft,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            base64Decode(attachedImageBase64!),
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            attachedImageBase64 = null;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: messageController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: "Ask anything...",
                        prefixIcon: const Icon(Icons.message, color: Color(0xFF6C63FF)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.image, color: Color(0xFF6C63FF)),
                    onPressed: () async {
                      final picker = ImagePicker();
                      final pickedImage = await picker.pickImage(source: ImageSource.gallery);
                      if (pickedImage != null) {
                        final bytes = await pickedImage.readAsBytes();
                        setState(() {
                          attachedImageBase64 = base64Encode(bytes);
                        });
                      }
                    },
                  ),
                  isLoading
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12.0),
                          child: SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.send, color: Color(0xFF6C63FF)),
                          onPressed: () {
                            final picker = ImagePicker();
                  final pickedImage = await picker.pickImage(source: ImageSource.gallery);
                  if (pickedImage != null) {
                    final bytes = await pickedImage.readAsBytes();
                    setState(() {
                      attachedImageBase64 = base64Encode(bytes);
                    });
                  }
                },
              ),
              isLoading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.0),
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      icon: Icon(Icons.send),
                      onPressed: () async {
                        String question = messageController.text.trim();
                        if (question.isEmpty && attachedImageBase64 == null) return;

                        final openAiKey = dotenv.env['OPENAI_API_KEY'];
                        final headers = {
                          "Content-Type": "application/json",
                          "Authorization": "Bearer $openAiKey"
                        };

                        setState(() {
                          isLoading = true;
                        });

                        final lower = question.toLowerCase();
                        final isImagePrompt = lower.startsWith("generate") ||
                            lower.startsWith("create") ||
                            lower.contains("generate an image") ||
                            lower.contains("create an image");

                        if (isImagePrompt) {
                          messages.add({"role": "user", "content": question});
                          try {
                            final resp = await http.post(
                              Uri.parse("https://api.openai.com/v1/images/generations"),
                              headers: headers,
                              body: jsonEncode({
                                "prompt": question,
                                "n": 1,
                                "size": "512x512"
                              }),
                            );

                            final imageUrl = jsonDecode(resp.body)['data'][0]['url'];
                            setState(() {
                              messages.add({
                                "role": "assistant",
                                "content": "Here is the image you requested:",
                                "imageUrl": imageUrl
                              });
                            });
                          } catch (e) {
                            print("DALL·E Error: $e");
                          }
                        } else if (attachedImageBase64 != null) {
                          messages.add({
                            "role": "user",
                            "content": question.isEmpty ? "[Image]" : question,
                            "image": attachedImageBase64
                          });

                          var body = jsonEncode({
                            "model": "gpt-4o",
                            "messages": [
                              {
                                "role": "user",
                                "content": [
                                  {
                                    "type": "text",
                                    "text": question.isEmpty ? "Describe this image" : question
                                  },
                                  {
                                    "type": "image_url",
                                    "image_url": {
                                      "url": "data:image/jpeg;base64,$attachedImageBase64"
                                    }
                                  }
                                ]
                              }
                            ]
                          });

                          try {
                            final resp = await http.post(
                              Uri.parse("https://api.openai.com/v1/chat/completions"),
                              headers: headers,
                              body: body,
                            );
                            final answer = jsonDecode(resp.body)['choices'][0]['message']['content'];
                            setState(() {
                              messages.add({"role": "assistant", "content": answer});
                              attachedImageBase64 = null;
                            });
                          } catch (err) {
                            print("Image+Text error: $err");
                          }
                        } else {
                          messages.add({"role": "user", "content": question});

                          var body = jsonEncode({
                            "model": "gpt-4o",
                            "messages": messages.map((msg) => {
                                  "role": msg['role'],
                                  "content": msg['content']
                                }).toList()
                          });

                          try {
                            final resp = await http.post(
                              Uri.parse("https://api.openai.com/v1/chat/completions"),
                              headers: headers,
                              body: body,
                            );
                            final answer = jsonDecode(resp.body)['choices'][0]['message']['content'];
                            setState(() {
                              messages.add({"role": "assistant", "content": answer});
                            });
                          } catch (err) {
                            print("Text error: $err");
                          }
                        }

                        messageController.clear();
                        isLoading = false;
                        scrollToBottom();
                          },
                        )
                ],
              )
            ],
          ),
        )
      ],
    ),
  );
}
