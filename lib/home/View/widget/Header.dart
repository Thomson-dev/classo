import 'package:classo/home/model/home.dart';
import 'package:flutter/material.dart';

class Header extends StatelessWidget {
  final Student student;
  const Header({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Classo.',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
        ),
        Tooltip(
          message: student.name,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {},
            child: CircleAvatar(
              radius: 20,
              backgroundImage: NetworkImage(
                'https://api.dicebear.com/7.x/bottts/png?seed=${student.name}',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

