import 'package:classo/home/model/home.dart';
import 'package:flutter/material.dart';

class Header extends StatelessWidget {
  final Student? student;
  const Header({super.key, this.student});

  @override
  Widget build(BuildContext context) {
    final name = student?.name ?? 'Scholar';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Classo.',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
        ),
        Tooltip(
          message: name,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {},
            child: CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xFFE3EDFE),
              backgroundImage: NetworkImage(
                'https://api.dicebear.com/7.x/bottts/png?seed=$name',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

